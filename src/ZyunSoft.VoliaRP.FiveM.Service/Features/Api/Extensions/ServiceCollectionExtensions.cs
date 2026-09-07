using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.IpQuery.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Weather.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Api.Extensions;

/// <summary>
/// Компонує залежності API-фіч.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddApi(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddIpQuery()
			.AddWeather(configuration);
	}
}
