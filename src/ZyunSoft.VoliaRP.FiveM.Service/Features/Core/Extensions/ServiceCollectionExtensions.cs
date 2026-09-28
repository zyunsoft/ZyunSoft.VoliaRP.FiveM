using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Extensions;

/// <summary>
/// Компонує залежності core-фіч.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCore(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddEvents(configuration)
			.AddInventories()
			.AddIpQuery(configuration);
	}
}
