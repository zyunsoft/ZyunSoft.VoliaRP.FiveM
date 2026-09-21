using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast;

/// <summary>
/// Повідомляє FiveM про зміну прогнозу погоди.
/// </summary>
[EventPayloadType(EventType)]
public sealed class WeatherForecastUpdatedEvent : IEventPayload
{
	public const string EventType = "weather.forecast.updated";

	public WeatherForecast Forecast { get; init; } = null!;
}
