using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Current.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Forecast.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Extensions;

/// <summary>
/// Компонує синхронізатори погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddWeather(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCurrent(configuration)
			.AddForecast(configuration);
	}
}
