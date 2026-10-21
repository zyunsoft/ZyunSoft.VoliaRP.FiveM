using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Extensions;

/// <summary>Реєструє групи провайдерів повітряних тривог у порядку резервування.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddProviders(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddUbilling(configuration);
	}
}
