using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Forecast.Extensions;

/// <summary>
/// Реєструє модуль прогнозу погоди.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddForecast(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services.AddPersistence(configuration);
	}
}
