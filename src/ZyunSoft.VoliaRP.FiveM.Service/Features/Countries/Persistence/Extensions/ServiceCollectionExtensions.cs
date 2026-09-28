using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddCache(configuration);
		_ = services.AddSingleton<ICountryRepository, CountryPersistence>();

		return services;
	}
}
