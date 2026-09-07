using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.CurrentSynchronization.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.CurrentSynchronization.Extensions;

/// <summary>
/// Реєструє workflow синхронізації поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCurrentSynchronization(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddScoped<WeatherCurrentSynchronizationWorkflow>();

		return services
			.AddPresentation(configuration)
			.AddEventPayload<WeatherCurrentUpdatedEvent>();
	}
}
