namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

/// <summary>
/// Містить стабільний wire-тип event для payload-класу.
/// </summary>
[AttributeUsage(AttributeTargets.Class, Inherited = false)]
public sealed class EventPayloadTypeAttribute(string type) : Attribute
{
	public string Type { get; } = type;
}
