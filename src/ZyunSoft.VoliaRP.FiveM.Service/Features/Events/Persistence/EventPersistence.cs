using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Persistence;

/// <summary>
/// PostgreSQL persistence для events.
/// </summary>
internal sealed class EventPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	EventSerializer serializer) : IEventRepository
{
	private readonly EventSerializer eventSerializer = serializer;

	public async Task CreateAsync(Event @event, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(@event);

		await CreateAsyncCore(@event, eventSerializer.Serialize(@event.Payload), cancellationToken);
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
				context,
				created_at,
				lease_until,
				attempt_count,
				acknowledged_at
			)
			VALUES (
				@Id,
				@Type,
				CAST(@Payload AS jsonb),
				CAST(@Context AS jsonb),
				@CreatedAt,
				@LeaseUntil,
				@AttemptCount,
				@AcknowledgedAt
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
				Context = eventSerializer.SerializeContext(@event.Context),
				@event.CreatedAt,
				@event.LeaseUntil,
				@event.AttemptCount,
				@event.AcknowledgedAt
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

	public async Task<IReadOnlyList<Event>> PollAsync(
		int take,
		DateTimeOffset now,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default)
	{
		if (take <= 0)
		{
			throw new EventPollTakeMustBeGreaterThanZeroException();
		}

		if (leaseDuration <= TimeSpan.Zero)
		{
			throw new EventLeaseDurationMustBeGreaterThanZeroException();
		}

		const string sql = """
			WITH candidates AS (
				SELECT id
				FROM events
				WHERE acknowledged_at IS NULL
					AND (lease_until IS NULL OR lease_until <= @Now)
				ORDER BY sequence
				LIMIT @Take
				FOR UPDATE SKIP LOCKED
			)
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
				events.context::text AS Context,
				events.created_at AS CreatedAt,
				events.lease_until AS LeaseUntil,
				events.attempt_count AS AttemptCount,
				events.acknowledged_at AS AcknowledgedAt;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				Take = take,
				Now = now,
				LeaseUntil = now.Add(leaseDuration)
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			IEnumerable<EventRow> rows = await transaction.Connection.QueryAsync<EventRow>(command);
			return [.. rows.Select(row => row.ToDomain(eventSerializer))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		IEnumerable<EventRow> persistedRows = await connection.QueryAsync<EventRow>(command);
		return [.. persistedRows.Select(row => row.ToDomain(eventSerializer))];
	}

	public async Task AcknowledgeAsync(
		Guid eventId,
		DateTimeOffset acknowledgedAt,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			UPDATE events
			SET acknowledged_at = @AcknowledgedAt,
				lease_until = NULL
			WHERE id = @EventId
				AND acknowledged_at IS NULL;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				AcknowledgedAt = acknowledgedAt,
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

	public async Task DeleteAcknowledgedOlderThanAsync(
		DateTimeOffset threshold,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			DELETE FROM events
			WHERE acknowledged_at IS NOT NULL
				AND acknowledged_at < @Threshold;
			""";

		CommandDefinition command = new(
			commandText: sql,
			parameters: new
			{
				Threshold = threshold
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

	private sealed class EventRow
	{
		public required Guid Id { get; init; }

		public required long Sequence { get; init; }

		public required string Type { get; init; }

		public required string Payload { get; init; }

		public string? Context { get; init; }

		public required DateTimeOffset CreatedAt { get; init; }

		public DateTimeOffset? LeaseUntil { get; init; }

		public required int AttemptCount { get; init; }

		public DateTimeOffset? AcknowledgedAt { get; init; }

		public Event<IEventPayload> ToDomain(EventSerializer serializer)
		{
			IEventPayload payload = serializer.Deserialize(Type, Payload);
			EventContext? context = serializer.DeserializeContext(Context);

			return Event.Restore(
				id: Id,
				sequence: Sequence,
				type: Type,
				payload: payload,
				context: context,
				createdAt: CreatedAt,
				leaseUntil: LeaseUntil,
				attemptCount: AttemptCount,
				acknowledgedAt: AcknowledgedAt);
		}
	}
}
