namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

/// <summary>
/// Містить відповідності типу event до CLR-типу payload.
/// </summary>
public sealed class EventPayloadTypeRegistryOptions
{
	public IDictionary<string, Type> PayloadTypes { get; } = new Dictionary<string, Type>(StringComparer.Ordinal);
}
