namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.UseCases.Synchronize.Presentation.Extensions;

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

		_ = services.AddOptions<WeatherForecastSynchronizationOptions>()
			.Bind(configuration.GetSection(WeatherForecastSynchronizationOptions.SectionName))
			.Validate(
				options => options.Interval > TimeSpan.Zero,
				$"Значення налаштування '{WeatherForecastSynchronizationOptions.SectionName}:Interval' має бути більшим за нуль.")
			.ValidateOnStart();

		return services.AddHostedService<WeatherForecastSynchronizationBackgroundService>();
	}
}
