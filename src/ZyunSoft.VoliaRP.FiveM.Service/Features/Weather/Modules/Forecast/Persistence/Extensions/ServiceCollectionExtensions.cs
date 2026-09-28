using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Forecast.Persistence.Extensions;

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

		_ = services.AddOptions<WeatherForecastOptions>()
			.Bind(configuration.GetSection(WeatherForecastOptions.SectionName))
			.Validate(
				options => options.Days is >= 1 and <= 14,
				$"Значення налаштування '{WeatherForecastOptions.SectionName}:Days' має бути від 1 до 14.")
			.ValidateOnStart();

		_ = services.AddCache(configuration);

		_ = services.AddHttpClient<WeatherForecastClient>((serviceProvider, client) =>
		{
			WeatherOptions weatherOptions = serviceProvider
				.GetRequiredService<IOptions<WeatherOptions>>()
				.Value;

			client.BaseAddress = new Uri(WeatherApiClient.BaseAddress, UriKind.Absolute);
			client.Timeout = TimeSpan.FromMilliseconds(weatherOptions.RequestTimeoutMilliseconds);
		});

		_ = services.AddScoped<IWeatherForecastRepository>(serviceProvider =>
			serviceProvider.GetRequiredService<WeatherForecastClient>());

		return services;
	}
}
