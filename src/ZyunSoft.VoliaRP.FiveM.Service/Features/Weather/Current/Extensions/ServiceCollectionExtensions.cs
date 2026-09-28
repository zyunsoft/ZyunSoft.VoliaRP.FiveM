using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Presentation.Synchronization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Extensions;

/// <summary>
/// Реєструє модуль поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCurrent(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddPersistence()
			.AddScoped<WeatherCurrentSynchronizationService>()
			.AddPresentation(configuration)
			.AddEventPayload<WeatherCurrentUpdatedEvent>();
	}
}
