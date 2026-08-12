namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Містить стабільний wire-тип service event для payload-класу.
/// </summary>
[AttributeUsage(AttributeTargets.Class, Inherited = false)]
public sealed class ServiceEventTypeAttribute(string type) : Attribute
{
	public string Type { get; } = type;
}
