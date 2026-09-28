using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Extensions;

/// <summary>
/// Реєструє модуль прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddForecast(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPersistence(configuration)
			.AddUseCases(configuration)
			.AddEventPayload<WeatherForecastUpdatedEvent>();
	}
}
