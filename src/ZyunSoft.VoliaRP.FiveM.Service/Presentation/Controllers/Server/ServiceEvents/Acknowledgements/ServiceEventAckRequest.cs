namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.ServiceEvents.Acknowledgements;

/// <summary>
/// Параметри ack-запиту до service events.
/// </summary>
public sealed class ServiceEventAckRequest
{
	public Guid? EventId { get; init; }
}
