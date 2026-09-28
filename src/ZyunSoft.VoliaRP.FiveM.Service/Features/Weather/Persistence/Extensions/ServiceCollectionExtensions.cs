namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Extensions;

/// <summary>
/// Реєструє спільну persistence-інфраструктуру Weather.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<WeatherOptions>()
			.Bind(configuration.GetSection(WeatherOptions.SectionName))
			.Validate(
				options => !string.IsNullOrWhiteSpace(options.ApiKey),
				$"Значення налаштування '{WeatherOptions.SectionName}:ApiKey' не може бути порожнім.")
			.Validate(
				options => !string.IsNullOrWhiteSpace(options.Location),
				$"Значення налаштування '{WeatherOptions.SectionName}:Location' не може бути порожнім.")
			.Validate(
				options => options.RequestTimeoutMilliseconds > 0,
				$"Значення налаштування '{WeatherOptions.SectionName}:RequestTimeoutMilliseconds' має бути більшим за нуль.")
			.ValidateOnStart();

		return services;
	}
}
