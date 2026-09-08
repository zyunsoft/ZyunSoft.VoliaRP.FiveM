using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Weather.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Synchronizers.Extensions;

/// <summary>
/// Компонує всі workflow-синхронізатори.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSynchronizers(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddWeather(configuration);
	}
}
