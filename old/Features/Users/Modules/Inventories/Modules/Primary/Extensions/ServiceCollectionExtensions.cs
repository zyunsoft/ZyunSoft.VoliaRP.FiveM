using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary.Extensions;

/// <summary>
/// Реєструє основний інвентар користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPrimaryInventory(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.Configure<InventoryTypeOptions>(options =>
			options.Register(
				UserInventory.OwnerType,
				UserPrimaryInventory.Type,
				static (id, data) => new UserPrimaryInventory(id, data)));
		return services;
	}
}
