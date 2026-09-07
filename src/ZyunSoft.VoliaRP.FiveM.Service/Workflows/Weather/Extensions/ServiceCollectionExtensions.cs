using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.CurrentSynchronization.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.ForecastSynchronization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.Extensions;

/// <summary>
/// Компонує погодні workflow.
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
			.AddCurrentSynchronization(configuration)
			.AddForecastSynchronization(configuration);
	}
}
