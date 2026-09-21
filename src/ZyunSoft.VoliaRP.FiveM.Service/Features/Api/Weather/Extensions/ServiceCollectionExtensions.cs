
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Extensions;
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
			.AddModules(configuration)
			.AddUseCases(configuration);
	}
}
