namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache.Extensions;

/// <summary>
/// Реєструє кеш обмежень країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<CountryRestrictionCacheOptions>()
			.Bind(configuration.GetSection(CountryRestrictionCacheOptions.SectionName))
			.Validate(
				options => options.TimeToLive > TimeSpan.Zero,
				$"Значення налаштування '{CountryRestrictionCacheOptions.SectionName}:TimeToLive' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddSingleton<CountryRestrictionCache>();

		return services;
	}
}
