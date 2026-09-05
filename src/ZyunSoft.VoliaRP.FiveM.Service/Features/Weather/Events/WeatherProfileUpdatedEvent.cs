using ZyunSoft.VoliaRP.FiveM.Service.Features.Events;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Events;

/// <summary>
/// Повідомляє FiveM про зміну погодного профілю.
/// </summary>
[EventType(EventType)]
public sealed class WeatherProfileUpdatedEvent : IEventPayload
{
	public const string EventType = "weather.profile.updated";

	public WeatherProfile Profile { get; init; } = null!;
}
