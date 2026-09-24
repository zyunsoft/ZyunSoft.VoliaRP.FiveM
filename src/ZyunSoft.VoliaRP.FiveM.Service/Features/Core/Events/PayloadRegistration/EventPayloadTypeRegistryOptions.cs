namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.PayloadRegistration;

/// <summary>
/// Містить відповідності типу event до CLR-типу payload.
/// </summary>
public sealed class EventPayloadTypeRegistryOptions
{
	public IDictionary<string, Type> PayloadTypes { get; } = new Dictionary<string, Type>(StringComparer.Ordinal);
}
