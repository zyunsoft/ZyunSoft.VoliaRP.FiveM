using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Identity.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Messaging.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddServiceInfrastructureDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCacheDependencies(configuration)
			.AddDatabaseDependencies(configuration)
			.AddMessagingDependencies(configuration)
			.AddSecurityDependencies()
			.AddIdentityClientDependencies();
	}
}
