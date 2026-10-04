using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Extensions;

/// <summary>
/// Реєструє модулі фічі користувачів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddModules(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddInventories();
	}
}
