using ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSessionDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddPersistenceDependencies();
	}
}
