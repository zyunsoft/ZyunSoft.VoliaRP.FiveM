using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast;

/// <summary>
/// Повідомляє FiveM про зміну прогнозу погоди.
/// </summary>
[EventPayloadType(EventType)]
public sealed class WeatherForecastUpdatedEvent : IEventPayload
{
	public const string EventType = "weather.forecast.updated";

	public WeatherForecast Forecast { get; init; } = null!;
}
