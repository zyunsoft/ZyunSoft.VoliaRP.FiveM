using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності користувачів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<UserCache>();
		_ = services.AddScoped<IUserRepository, UserPersistence>();

		return services;
	}
}
