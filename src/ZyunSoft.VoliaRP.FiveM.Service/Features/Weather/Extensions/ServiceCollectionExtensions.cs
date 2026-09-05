using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Events.PayloadRegistration.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Events;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.WeatherApi;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Extensions;

/// <summary>
/// Реєструє залежності погодної фічі.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWeatherDependencies(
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

		_ = services.AddHttpClient<WeatherApiClient>((serviceProvider, client) =>
		{
			WeatherOptions weatherOptions = serviceProvider
				.GetRequiredService<IOptions<WeatherOptions>>()
				.Value;

			client.BaseAddress = new Uri(
				weatherOptions.ApiBaseAddress.TrimEnd('/') + "/",
				UriKind.Absolute);
			client.Timeout = TimeSpan.FromMilliseconds(
				weatherOptions.RequestTimeoutMilliseconds);
		});

		_ = services.AddSingleton<WeatherCache>();
		_ = services.AddSingleton<IWeatherSnapshotReader>(serviceProvider =>
			serviceProvider.GetRequiredService<WeatherCache>());
		_ = services.AddHostedService<WeatherSynchronizationService>();

		return services.AddEventPayload<WeatherProfileUpdatedEvent>();
	}

	private static void Validate(WeatherOptions options)
	{
		if (string.IsNullOrWhiteSpace(options.Location))
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:Location' не може бути порожнім.");
		}

		if (!Uri.TryCreate(options.ApiBaseAddress, UriKind.Absolute, out Uri? apiBaseAddress)
			|| (!string.Equals(apiBaseAddress.Scheme, Uri.UriSchemeHttp, StringComparison.OrdinalIgnoreCase)
				&& !string.Equals(apiBaseAddress.Scheme, Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase)))
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:ApiBaseAddress' має бути HTTP(S)-адресою.");
		}

		if (options.SynchronizationInterval <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:SynchronizationInterval' має бути більшим за нуль.");
		}

		if (options.RequestTimeoutMilliseconds <= 0)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:RequestTimeoutMilliseconds' має бути більшим за нуль.");
		}

		if (options.CacheTimeToLive <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{WeatherOptions.SectionName}:CacheTimeToLive' має бути більшим за нуль.");
		}
	}
}
