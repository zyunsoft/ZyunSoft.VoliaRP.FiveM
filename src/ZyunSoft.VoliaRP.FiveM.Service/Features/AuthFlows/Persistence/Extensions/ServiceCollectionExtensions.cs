namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddSingleton<AuthFlowCache>()
			.AddSingleton<IAuthFlowRepository, AuthFlowPersistence>();
	}
}
