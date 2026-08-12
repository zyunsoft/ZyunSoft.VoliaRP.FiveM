using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.Persistence;

/// <summary>
/// PostgreSQL persistence для service events.
/// </summary>
internal sealed class ServiceEventPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	ServiceEventSerializer serializer) : IServiceEventRepository
{
	private readonly ServiceEventSerializer serviceEventSerializer = serializer;

	public async Task CreateAsync(ServiceEvent serviceEvent, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(serviceEvent);

		await CreateAsyncCore(serviceEvent, serviceEventSerializer.Serialize(serviceEvent.Payload), cancellationToken);
	}

	private async Task CreateAsyncCore(
		ServiceEvent serviceEvent,
		string serializedPayload,
		CancellationToken cancellationToken)
	{
		ArgumentNullException.ThrowIfNull(serviceEvent);

		const string sql = """
			INSERT INTO service_events (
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
				serviceEvent.Id,
				serviceEvent.Type,
				Payload = serializedPayload,
				Context = serviceEventSerializer.SerializeContext(serviceEvent.Context),
				serviceEvent.CreatedAt,
				serviceEvent.LeaseUntil,
				serviceEvent.AttemptCount,
				serviceEvent.AcknowledgedAt
			},
			transaction: transaction.Transaction,
			cancellationToken: cancellationToken);

		if (transaction.Connection is not null)
		{
			var sequence = await transaction.Connection.ExecuteScalarAsync<long>(command);
			serviceEvent.AssignSequence(sequence);
			return;
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		var createdSequence = await connection.ExecuteScalarAsync<long>(command);
		serviceEvent.AssignSequence(createdSequence);
	}

	public async Task<IReadOnlyList<ServiceEvent>> PollAsync(
		int take,
		DateTimeOffset now,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default)
	{
		if (take <= 0)
		{
			throw new ServiceEventPollTakeMustBeGreaterThanZeroException();
		}

		if (leaseDuration <= TimeSpan.Zero)
		{
			throw new ServiceEventLeaseDurationMustBeGreaterThanZeroException();
		}

		const string sql = """
			WITH candidates AS (
				SELECT id
				FROM service_events
				WHERE acknowledged_at IS NULL
					AND (lease_until IS NULL OR lease_until <= @Now)
				ORDER BY sequence
				LIMIT @Take
				FOR UPDATE SKIP LOCKED
			)
			UPDATE service_events AS service_events
			SET lease_until = @LeaseUntil,
				attempt_count = service_events.attempt_count + 1
			FROM candidates
			WHERE service_events.id = candidates.id
			RETURNING
				service_events.id,
				service_events.sequence,
				service_events.type,
				service_events.payload::text AS payload,
				service_events.context::text AS Context,
				service_events.created_at AS CreatedAt,
				service_events.lease_until AS LeaseUntil,
				service_events.attempt_count AS AttemptCount,
				service_events.acknowledged_at AS AcknowledgedAt;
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
			IEnumerable<ServiceEventRow> rows = await transaction.Connection.QueryAsync<ServiceEventRow>(command);
			return [.. rows.Select(row => row.ToDomain(serviceEventSerializer))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		IEnumerable<ServiceEventRow> persistedRows = await connection.QueryAsync<ServiceEventRow>(command);
		return [.. persistedRows.Select(row => row.ToDomain(serviceEventSerializer))];
	}

	public async Task AcknowledgeAsync(
		Guid eventId,
		DateTimeOffset acknowledgedAt,
		CancellationToken cancellationToken = default)
	{
		const string sql = """
			UPDATE service_events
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
			DELETE FROM service_events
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

	private sealed class ServiceEventRow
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

		public ServiceEvent<IServiceEventPayload> ToDomain(ServiceEventSerializer serializer)
		{
			IServiceEventPayload payload = serializer.Deserialize(Type, Payload);
			ServiceEventContext? context = serializer.DeserializeContext(Context);

			return ServiceEvent.Restore(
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
