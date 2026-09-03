namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events.Presentation.Controllers.Api.FiveM.Server.Acknowledgements;

/// <summary>
/// Параметри ack-запиту до events.
/// </summary>
public sealed class EventAckRequest
{
	public Guid? EventId { get; init; }
}
