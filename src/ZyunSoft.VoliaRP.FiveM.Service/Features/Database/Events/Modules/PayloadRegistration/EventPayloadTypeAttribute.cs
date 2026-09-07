namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

/// <summary>
/// Містить стабільний wire-тип event для payload-класу.
/// </summary>
[AttributeUsage(AttributeTargets.Class, Inherited = false)]
public sealed class EventPayloadTypeAttribute(string type) : Attribute
{
	public string Type { get; } = type;
}
