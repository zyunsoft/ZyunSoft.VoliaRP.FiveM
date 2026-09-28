namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Acknowledge;

/// <summary>
/// Підтверджує обробку події її споживачем.
/// </summary>
public sealed class EventAcknowledgeUseCase(IEventRepository eventRepository)
{
	public Task ExecuteAsync(
		Guid eventId,
		CancellationToken cancellationToken = default)
	{
		return eventRepository.AcknowledgeAsync(eventId, cancellationToken);
	}
}
