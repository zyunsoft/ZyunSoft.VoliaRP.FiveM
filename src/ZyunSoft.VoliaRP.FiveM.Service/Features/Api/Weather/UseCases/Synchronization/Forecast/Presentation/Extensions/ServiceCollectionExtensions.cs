namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Forecast.Presentation.Extensions;

/// <summary>
/// Реєструє presentation-запуск синхронізації прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		WeatherForecastSynchronizationOptions options = new();
		configuration.GetSection(WeatherForecastSynchronizationOptions.SectionName).Bind(options);
		Validate(options);

		_ = services.AddOptions<WeatherForecastSynchronizationOptions>()
			.Bind(configuration.GetSection(WeatherForecastSynchronizationOptions.SectionName));

		return services.AddHostedService<WeatherForecastSynchronizationBackgroundService>();
	}

	private static void Validate(WeatherForecastSynchronizationOptions options)
	{
		if (options.Interval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherForecastSynchronizationOptions.SectionName}:Interval' має бути більшим за нуль.");
		}

		if (options.CacheTimeToLive <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherForecastSynchronizationOptions.SectionName}:CacheTimeToLive' має бути більшим за нуль.");
		}
	}
}
