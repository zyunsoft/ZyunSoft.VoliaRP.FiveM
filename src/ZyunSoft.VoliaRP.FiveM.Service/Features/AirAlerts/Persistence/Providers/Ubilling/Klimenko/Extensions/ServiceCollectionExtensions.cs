using ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Persistence.Providers.Ubilling.Klimenko.Extensions;

/// <summary>Реєструє клієнт джерела Vadym Klymenko.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddKlimenko(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddUbillingHttpClient<KlimenkoClient>();
	}
}
