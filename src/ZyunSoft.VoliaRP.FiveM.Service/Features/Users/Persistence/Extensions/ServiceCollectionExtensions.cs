using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Serialization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності користувачів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPersistence(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services
			.AddSerialization()
			.AddSingleton<UserCache>();
		_ = services.AddScoped<IUserRepository, UserPersistence>();

		return services;
	}
}
