using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery.Extensions;

/// <summary>
/// Реєструє фічу інтеграції з ipquery.io.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddIpQuery(
		this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddPersistence();
	}
}
