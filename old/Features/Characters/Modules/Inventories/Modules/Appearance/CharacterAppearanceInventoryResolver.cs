using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;

/// <summary>
/// Розв'язує інвентар зовнішності конкретного персонажа.
/// </summary>
public sealed class CharacterAppearanceInventoryResolver(
	InventoryResolver inventoryResolver)
{
	public Task<CharacterAppearanceInventory> ResolveAsync(
		ItemInstanceId characterId,
		bool createIfMissing,
		CancellationToken cancellationToken)
	{
		return inventoryResolver.ResolveAsync<CharacterAppearanceInventory>(
			CharacterAppearanceInventory.IdFor(characterId),
			createIfMissing,
			cancellationToken);
	}
}
