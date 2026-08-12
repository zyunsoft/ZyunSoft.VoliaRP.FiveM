
using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAuthFlowDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddPersistenceDependencies();
	}
}
