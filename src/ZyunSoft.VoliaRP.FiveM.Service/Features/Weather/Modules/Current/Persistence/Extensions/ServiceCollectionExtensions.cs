using Microsoft.Extensions.Options;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Current.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності модуля поточної погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddCache(configuration);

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

		_ = services.AddScoped<IWeatherCurrentRepository>(serviceProvider =>
			serviceProvider.GetRequiredService<WeatherCurrentClient>());

		return services;
	}
}
