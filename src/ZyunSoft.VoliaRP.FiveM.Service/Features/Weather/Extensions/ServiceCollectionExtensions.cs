
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Weather.Extensions;
/// <summary>
/// Реєструє залежності погодної фічі.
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
			.AddPersistence(configuration)
			.AddModules(configuration);
	}
}
