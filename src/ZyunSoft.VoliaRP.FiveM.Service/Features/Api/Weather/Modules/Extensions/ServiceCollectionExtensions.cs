
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Current.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Extensions;
/// <summary>
/// Компонує модулі погодної фічі.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCurrent()
			.AddForecast(configuration);
	}
}
