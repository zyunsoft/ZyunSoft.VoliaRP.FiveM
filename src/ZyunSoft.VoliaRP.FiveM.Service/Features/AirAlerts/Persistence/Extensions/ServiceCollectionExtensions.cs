using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Extensions;

/// <summary>Реєструє клієнт агрегатора, кеш і провайдери джерел.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddCache(configuration);
		_ = services.AddScoped<IAirAlertRepository, AirAlertClient>();

		return services
			.AddProviders(configuration);
	}
}
