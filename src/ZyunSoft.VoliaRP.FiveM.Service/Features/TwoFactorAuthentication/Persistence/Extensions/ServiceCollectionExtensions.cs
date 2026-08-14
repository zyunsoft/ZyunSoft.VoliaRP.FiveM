namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication.Persistence.Extensions;

internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddSingleton<TwoFactorAuthenticationCache>()
			.AddSingleton<ITwoFactorAuthenticationRepository, TwoFactorAuthenticationPersistence>();
	}
}
