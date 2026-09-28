namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache.Extensions;

/// <summary>
/// Реєструє кеш довідника країн.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<CountryCacheOptions>()
			.Bind(configuration.GetSection(CountryCacheOptions.SectionName))
			.Validate(
				options => options.TimeToLive > TimeSpan.Zero,
				$"Значення налаштування '{CountryCacheOptions.SectionName}:TimeToLive' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddSingleton<CountryCache>();

		return services;
	}
}
