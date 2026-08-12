namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Технічний контекст, який пояснює походження service event.
/// </summary>
public sealed class ServiceEventContext
{
	public long? PlayerId { get; init; }

	public int? PlayerSource { get; init; }

	public string? CorrelationId { get; init; }

	public string? RequestId { get; init; }

	public string? Origin { get; init; }

	public long? StateRevision { get; init; }
}
