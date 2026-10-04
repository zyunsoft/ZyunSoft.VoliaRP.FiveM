using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Policies;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Extensions;

/// <summary>
/// Реєструє інвентарі персонажа та їхні типи власників.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddInventories(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		_ = services.Configure<InventoryItemOwnershipOptions>(options =>
			options.AddOwnerType(CharacterInventory.OwnerType));
		_ = services.AddScoped<IInventoryItemTransferRule, CharacterInventoryTransferRule>();
		return services.AddAppearanceInventory();
	}
}
