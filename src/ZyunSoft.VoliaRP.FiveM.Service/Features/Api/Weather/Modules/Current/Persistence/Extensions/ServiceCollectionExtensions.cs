using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddHttpClient<WeatherCurrentClient>((serviceProvider, client) =>
		{
			WeatherOptions weatherOptions = serviceProvider
				.GetRequiredService<IOptions<WeatherOptions>>()
				.Value;

			client.BaseAddress = new Uri(
				WeatherApiClient.BaseAddress,
				UriKind.Absolute);
			client.Timeout = TimeSpan.FromMilliseconds(
				weatherOptions.RequestTimeoutMilliseconds);
		});

		_ = services.AddSingleton<WeatherCurrentCache>();
		_ = services.AddSingleton<IWeatherCurrentRepository>(serviceProvider =>
			serviceProvider.GetRequiredService<WeatherCurrentCache>());

		return services;
	}
}
