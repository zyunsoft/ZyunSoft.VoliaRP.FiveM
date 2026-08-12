namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration;

/// <summary>
/// Містить відповідності типу service event до CLR-типу payload.
/// </summary>
public sealed class ServiceEventPayloadTypeRegistryOptions
{
	public IDictionary<string, Type> PayloadTypes { get; } = new Dictionary<string, Type>(StringComparer.Ordinal);
}
