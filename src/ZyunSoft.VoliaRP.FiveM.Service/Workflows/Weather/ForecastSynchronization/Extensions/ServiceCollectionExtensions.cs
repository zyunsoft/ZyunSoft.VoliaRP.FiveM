using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.ForecastSynchronization.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.ForecastSynchronization.Extensions;

/// <summary>
/// Реєструє workflow синхронізації прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddForecastSynchronization(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddScoped<WeatherForecastSynchronizationWorkflow>();

		return services
			.AddPresentation(configuration)
			.AddEventPayload<WeatherForecastUpdatedEvent>();
	}
}
