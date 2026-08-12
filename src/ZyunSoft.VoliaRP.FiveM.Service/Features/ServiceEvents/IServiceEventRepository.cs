namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Надає доступ до журналу service events.
/// </summary>
public interface IServiceEventRepository
{
	Task CreateAsync(ServiceEvent serviceEvent, CancellationToken cancellationToken = default);

	Task<IReadOnlyList<ServiceEvent>> PollAsync(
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
