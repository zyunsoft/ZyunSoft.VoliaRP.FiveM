using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Extensions;

/// <summary>
/// Реєструє типи інвентарів користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddPrimaryInventory();
	}
}
