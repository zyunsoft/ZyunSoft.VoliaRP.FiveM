using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		WeatherForecastOptions options = new();
		configuration.GetSection(WeatherForecastOptions.SectionName).Bind(options);
		Validate(options);

		_ = services.AddOptions<WeatherForecastOptions>()
			.Bind(configuration.GetSection(WeatherForecastOptions.SectionName));

		_ = services.AddHttpClient<WeatherForecastClient>((serviceProvider, client) =>
		{
			WeatherOptions weatherOptions = serviceProvider
				.GetRequiredService<IOptions<WeatherOptions>>()
				.Value;

			client.BaseAddress = new Uri(WeatherApiClient.BaseAddress, UriKind.Absolute);
			client.Timeout = TimeSpan.FromMilliseconds(weatherOptions.RequestTimeoutMilliseconds);
		});

		_ = services.AddSingleton<WeatherForecastCache>();
		_ = services.AddSingleton<IWeatherForecastRepository>(serviceProvider =>
			serviceProvider.GetRequiredService<WeatherForecastCache>());

		return services;
	}

	private static void Validate(WeatherForecastOptions options)
	{
		if (options.Days is < 1 or > 14)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherForecastOptions.SectionName}:Days' має бути від 1 до 14.");
		}
	}
}
