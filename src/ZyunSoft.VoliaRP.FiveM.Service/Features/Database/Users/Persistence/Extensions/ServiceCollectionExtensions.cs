namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності користувачів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<UserCache>();
		_ = services.AddScoped<UserRepository, UserPersistence>();

		return services;
	}
}
