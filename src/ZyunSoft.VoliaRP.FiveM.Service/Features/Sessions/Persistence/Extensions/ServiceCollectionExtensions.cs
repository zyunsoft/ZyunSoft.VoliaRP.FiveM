namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddSingleton<SessionCache>()
			.AddSingleton<SessionRecoveryTokenProtector>()
			.AddSingleton<ISessionRepository, SessionPersistence>();
	}
}
