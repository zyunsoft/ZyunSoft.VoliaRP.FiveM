namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.UseCases.Synchronize.Presentation.Extensions;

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

		_ = services.AddOptions<WeatherCurrentSynchronizationOptions>()
			.Bind(configuration.GetSection(WeatherCurrentSynchronizationOptions.SectionName))
			.Validate(
				options => options.Interval > TimeSpan.Zero,
				$"Значення налаштування '{WeatherCurrentSynchronizationOptions.SectionName}:Interval' має бути більшим за нуль.")
			.ValidateOnStart();

		return services.AddHostedService<WeatherCurrentSynchronizationBackgroundService>();
	}
}
