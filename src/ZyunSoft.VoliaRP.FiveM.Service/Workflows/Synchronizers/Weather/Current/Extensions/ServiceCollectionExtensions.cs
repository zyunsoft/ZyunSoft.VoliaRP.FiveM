using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Current.Presentation.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Current.Extensions;

/// <summary>
/// Реєструє workflow синхронізації поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCurrent(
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
