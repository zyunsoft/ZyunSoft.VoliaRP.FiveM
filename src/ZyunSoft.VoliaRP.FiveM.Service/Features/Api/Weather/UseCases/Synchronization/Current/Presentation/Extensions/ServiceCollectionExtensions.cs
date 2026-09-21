namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Synchronization.Current.Presentation.Extensions;

/// <summary>
/// Реєструє presentation-запуск синхронізації поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPresentation(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		WeatherCurrentSynchronizationOptions options = new();
		configuration.GetSection(WeatherCurrentSynchronizationOptions.SectionName).Bind(options);
		Validate(options);

		_ = services.AddOptions<WeatherCurrentSynchronizationOptions>()
			.Bind(configuration.GetSection(WeatherCurrentSynchronizationOptions.SectionName));

		return services.AddHostedService<WeatherCurrentSynchronizationBackgroundService>();
	}

	private static void Validate(WeatherCurrentSynchronizationOptions options)
	{
		if (options.Interval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherCurrentSynchronizationOptions.SectionName}:Interval' має бути більшим за нуль.");
		}

		if (options.CacheTimeToLive <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherCurrentSynchronizationOptions.SectionName}:CacheTimeToLive' має бути більшим за нуль.");
		}
	}
}
