namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;

/// <summary>
/// Реєструє persistence локальних користувачів Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistenceDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<UserCache>();
		_ = services.AddScoped<IUserRepository, UserPersistence>();

		return services;
	}
}
