namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events;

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
		CancellationToken cancellationToken = default);

	Task DeleteOlderThanAsync(
		DateTimeOffset threshold,
		DateTimeOffset now,
		CancellationToken cancellationToken = default);
}
