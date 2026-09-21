using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Presentation.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Extensions;

/// <summary>
/// Реєструє use case синхронізації прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddForecast(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddScoped<WeatherForecastSynchronizationUseCase>();

		return services
			.AddPresentation(configuration)
			.AddEventPayload<WeatherForecastUpdatedEvent>();
	}
}
