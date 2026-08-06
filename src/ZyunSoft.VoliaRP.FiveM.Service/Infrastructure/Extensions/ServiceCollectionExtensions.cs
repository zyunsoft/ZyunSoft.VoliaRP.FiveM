using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Identity.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Messaging.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInfrastructureDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddCacheDependencies(configuration)
			.AddDatabaseDependencies(configuration)
			.AddIdentityDependencies(configuration)
			.AddMessagingDependencies(configuration)
			.AddSecurityDependencies()
			.AddSerializationDependencies();
	}
}
