using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Extensions;

/// <summary>
/// Реєструє залежності фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUsers(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddModules()
			.AddUseCases()
			.AddPersistence()
			.AddScoped<UserResolver>();
	}
}
