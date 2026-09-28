namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Cache.Extensions;

/// <summary>
/// Реєструє кеш прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCache(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<WeatherForecastCacheOptions>()
			.Bind(configuration.GetSection(WeatherForecastCacheOptions.SectionName))
			.Validate(
				options => options.TimeToLive > TimeSpan.Zero,
				$"Значення налаштування '{WeatherForecastCacheOptions.SectionName}:TimeToLive' має бути більшим за нуль.")
			.ValidateOnStart();

		_ = services.AddSingleton<WeatherForecastCache>();

		return services;
	}
}
