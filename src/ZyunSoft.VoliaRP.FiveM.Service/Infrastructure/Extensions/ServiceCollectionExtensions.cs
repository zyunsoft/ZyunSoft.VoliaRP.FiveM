using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		return services
			.AddSingleton(TimeProvider.System)
			.AddCache(configuration)
			.AddDatabase(configuration)
			.AddSecurity()
			.AddSerialization();
	}
}
