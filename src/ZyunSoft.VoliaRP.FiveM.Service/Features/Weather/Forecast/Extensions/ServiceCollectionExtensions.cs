using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Presentation.Synchronization.Extensions;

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
			.AddScoped<WeatherForecastSynchronizationService>()
			.AddPresentation(configuration)
			.AddEventPayload<WeatherForecastUpdatedEvent>();
	}
}
