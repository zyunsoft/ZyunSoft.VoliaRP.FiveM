namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

/// <summary>
/// Надає доступ до журналу events.
/// </summary>
public interface IEventRepository
{
	Task CreateAsync(Event @event, CancellationToken cancellationToken = default);

	Task<IReadOnlyList<Event>> PollAsync(
		int take,
		DateTimeOffset now,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default);

	Task AcknowledgeAsync(
		Guid eventId,
		DateTimeOffset acknowledgedAt,
		CancellationToken cancellationToken = default);

	Task DeleteAcknowledgedOlderThanAsync(
		DateTimeOffset threshold,
		CancellationToken cancellationToken = default);
}
