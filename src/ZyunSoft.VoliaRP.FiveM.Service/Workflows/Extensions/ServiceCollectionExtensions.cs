using ZyunSoft.VoliaRP.FiveM.Service.Workflows.CountryAccess.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Weather.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Extensions;

/// <summary>
/// Компонує залежності workflow-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає всі залежності workflow-рівня до контейнера.
	/// </summary>
	internal static IServiceCollection AddWorkflow(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCountryAccess()
			.AddWeather(configuration);
	}
}
