using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration;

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
