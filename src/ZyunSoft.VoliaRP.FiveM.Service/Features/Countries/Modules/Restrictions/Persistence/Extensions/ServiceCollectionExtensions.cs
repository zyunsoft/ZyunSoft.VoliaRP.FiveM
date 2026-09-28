using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля обмежень країн.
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
		_ = services.AddSingleton<ICountryRestrictionRepository, CountryRestrictionPersistence>();

		return services;
	}
}
