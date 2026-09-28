namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events;

/// <summary>
/// Описує операції зі сховищем подій.
/// </summary>
public interface IEventRepository
{
	Task CreateAsync(Event @event, CancellationToken cancellationToken = default);

	Task<IReadOnlyList<Event>> LeaseAvailableAsync(
		int take,
		DateTimeOffset now,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default);

	Task AcknowledgeAsync(
		Guid eventId,
		CancellationToken cancellationToken = default);

	Task DeleteExpiredAsync(
		DateTimeOffset now,
		CancellationToken cancellationToken = default);
}
