using Microsoft.Extensions.DependencyInjection;

using ZyunSoft.VoliaRP.FiveM.Server.Infrastructure.Identity.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Server.Infrastructure.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddServerInfrastructureDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddIdentityClientDependencies();
	}
}
