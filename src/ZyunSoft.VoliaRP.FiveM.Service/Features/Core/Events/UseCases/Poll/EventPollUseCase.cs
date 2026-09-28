namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Poll;

/// <summary>
/// Отримує чергову порцію подій для споживача.
/// </summary>
public sealed class EventPollUseCase(
	IEventRepository eventRepository,
	TimeProvider timeProvider)
{
	public Task<IReadOnlyList<Event>> ExecuteAsync(
		int take,
		TimeSpan leaseDuration,
		CancellationToken cancellationToken = default)
	{
		return eventRepository.LeaseAvailableAsync(
			take,
			timeProvider.GetUtcNow(),
			leaseDuration,
			cancellationToken);
	}
}
