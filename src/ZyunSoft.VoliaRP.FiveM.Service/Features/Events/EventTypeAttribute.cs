namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

/// <summary>
/// Містить стабільний wire-тип event для payload-класу.
/// </summary>
[AttributeUsage(AttributeTargets.Class, Inherited = false)]
public sealed class EventTypeAttribute(string type) : Attribute
{
	public string Type { get; } = type;
}
