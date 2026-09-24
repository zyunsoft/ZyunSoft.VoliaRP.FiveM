using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;

/// <summary>
/// Розв'язує інвентар зовнішності конкретного персонажа.
/// </summary>
public sealed class CharacterAppearanceInventoryResolver(
	InventoryResolver inventoryResolver)
{
	public Task<InventoryAggregate> ResolveAsync(
		ItemInstanceId characterId,
		bool createIfMissing,
		CancellationToken cancellationToken)
	{
		InventoryId inventoryId = new(
			CharacterInventoryCodes.OwnerType,
			characterId.Value,
			CharacterAppearanceInventoryCodes.Type);

		return inventoryResolver.ResolveAsync(
			inventoryId,
			createIfMissing,
			cancellationToken);
	}
}
