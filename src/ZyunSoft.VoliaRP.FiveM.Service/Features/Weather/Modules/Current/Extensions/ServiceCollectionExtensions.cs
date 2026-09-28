using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Policies.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Extensions;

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
			.AddPolicies(configuration)
			.AddPersistence(configuration)
			.AddScoped(static serviceProvider => new WeatherCurrentResolver(
				serviceProvider.GetRequiredService<IWeatherCurrentRepository>(),
				serviceProvider.GetRequiredService<WeatherSeasonalPolicy>()))
			.AddUseCases(configuration)
			.AddEventPayload<WeatherCurrentUpdatedEvent>();
	}
}
