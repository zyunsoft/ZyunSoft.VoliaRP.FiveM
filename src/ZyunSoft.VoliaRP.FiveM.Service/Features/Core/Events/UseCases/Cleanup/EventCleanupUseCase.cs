namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Cleanup;

/// <summary>
/// Видаляє події, строк зберігання яких минув.
/// </summary>
public sealed class EventCleanupUseCase(
	IEventRepository eventRepository,
	TimeProvider timeProvider)
{
	public Task ExecuteAsync(CancellationToken cancellationToken = default)
	{
		return eventRepository.DeleteExpiredAsync(
			timeProvider.GetUtcNow(),
			cancellationToken);
	}
}
