using Dapper;

using Microsoft.Extensions.Options;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence;

/// <summary>
/// Реалізує збереження та видачу подій із PostgreSQL.
/// </summary>
internal sealed class EventPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	EventSerializer serializer,
	IOptions<EventOptions> eventOptions) : IEventRepository
{
	private readonly TimeSpan retention = eventOptions.Value.Retention;

	public async Task CreateAsync(Event @event, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(@event);

		await CreateAsyncCore(@event, serializer.Serialize(@event.Payload), cancellationToken);
	}

	private async Task CreateAsyncCore(
		Event @event,
		string serializedPayload,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(@event);

		const string sql = """
			INSERT INTO events (
				id,
				type,
				payload,
				created_at,
				lease_until,
				attempt_count
			)
			VALUES (
				@Id,
				@Type,
				CAST(@Payload AS jsonb),
				@CreatedAt,
				@LeaseUntil,
				@AttemptCount
			)
			RETURNING sequence;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				@event.Id,
				@event.Type,
				Payload = serializedPayload,
				@event.CreatedAt,
				@event.LeaseUntil,
				@event.AttemptCount
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			var sequence = await transaction.Connection.ExecuteScalarAsync<long>(command);
			@event.AssignSequence(sequence);
			return;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		var createdSequence = await connection.ExecuteScalarAsync<long>(command);
		@event.AssignSequence(createdSequence);
	}

	public async Task<IReadOnlyList<Event>> LeaseAvailableAsync(
		int take,
		DateTimeOffset now,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			WITH candidates AS (
				SELECT id
				FROM events
				WHERE created_at >= @MinimumCreatedAt
					AND (lease_until IS NULL OR lease_until <= @Now)
				ORDER BY sequence
				LIMIT @Take
				FOR UPDATE SKIP LOCKED
			), leased AS (
				UPDATE events AS events
				SET lease_until = @LeaseUntil,
					attempt_count = events.attempt_count + 1
				FROM candidates
				WHERE events.id = candidates.id
				RETURNING
					events.id,
					events.sequence,
					events.type,
					events.payload::text AS payload,
					events.created_at AS CreatedAt,
					events.lease_until AS LeaseUntil,
					events.attempt_count AS AttemptCount
			)
			SELECT *
			FROM leased
			ORDER BY sequence;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				Take = take,
				Now = now,
				MinimumCreatedAt = now.Subtract(retention),
				LeaseUntil = now.Add(leaseDuration)
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			IEnumerable<EventModel> rows = await transaction.Connection.QueryAsync<EventModel>(command);
			return [.. rows.Select(row => row.ToDomain(serializer))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		IEnumerable<EventModel> persistedRows = await connection.QueryAsync<EventModel>(command);
		return [.. persistedRows.Select(row => row.ToDomain(serializer))];
	}

	public async Task AcknowledgeAsync(
		Guid eventId,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			DELETE FROM events
			WHERE id = @EventId;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				EventId = eventId
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			_ = await transaction.Connection.ExecuteAsync(command);
			return;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		_ = await connection.ExecuteAsync(command);
	}

	public async Task DeleteExpiredAsync(
		DateTimeOffset now,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			DELETE FROM events
			WHERE created_at < @MinimumCreatedAt
				AND (
					lease_until IS NULL
					OR lease_until <= @Now
				);
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				MinimumCreatedAt = now.Subtract(retention),
				Now = now
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			_ = await transaction.Connection.ExecuteAsync(command);
			return;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		_ = await connection.ExecuteAsync(command);
	}
}
