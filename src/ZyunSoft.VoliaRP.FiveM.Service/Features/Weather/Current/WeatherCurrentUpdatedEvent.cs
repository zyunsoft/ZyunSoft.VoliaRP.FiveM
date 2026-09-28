using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current;

/// <summary>
/// Повідомляє FiveM про зміну поточної погоди.
/// </summary>
[EventPayloadType(EventType)]
public sealed class WeatherCurrentUpdatedEvent : IEventPayload
{
	public const string EventType = "weather.current.updated";

	public WeatherCurrent Current { get; init; } = null!;
}
