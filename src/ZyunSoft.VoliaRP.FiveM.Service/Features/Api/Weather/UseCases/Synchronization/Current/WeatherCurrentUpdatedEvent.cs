using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current;

/// <summary>
/// Повідомляє FiveM про зміну поточної погоди.
/// </summary>
[EventPayloadType(EventType)]
public sealed class WeatherCurrentUpdatedEvent : IEventPayload
{
	public const string EventType = "weather.current.updated";

	public WeatherCurrent Current { get; init; } = null!;
}
