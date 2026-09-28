namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Cache.Extensions;

/// <summary>
/// Реєструє кеш поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<WeatherCurrentCacheOptions>()
			.Bind(configuration.GetSection(WeatherCurrentCacheOptions.SectionName))
			.Validate(
				options => options.TimeToLive > TimeSpan.Zero,
				$"Значення налаштування '{WeatherCurrentCacheOptions.SectionName}:TimeToLive' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddSingleton<WeatherCurrentCache>();

		return services;
	}
}
