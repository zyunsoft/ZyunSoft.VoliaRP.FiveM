namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence.Extensions;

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

		WeatherOptions options = new();
		configuration.GetSection(WeatherOptions.SectionName).Bind(options);
		Validate(options);

		_ = services.AddOptions<WeatherOptions>()
			.Bind(configuration.GetSection(WeatherOptions.SectionName));

		return services;
	}

	private static void Validate(WeatherOptions options)
	{
		if (string.IsNullOrWhiteSpace(options.Location))
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:Location' не може бути порожнім.");
		}

		if (options.RequestTimeoutMilliseconds <= 0)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:RequestTimeoutMilliseconds' має бути більшим за нуль.");
		}
	}
}
