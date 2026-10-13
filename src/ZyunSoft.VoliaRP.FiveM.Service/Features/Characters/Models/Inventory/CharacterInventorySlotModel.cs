using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Слот персонажа з предметом, тип якого визначає фіча персонажів.</summary>
public sealed record CharacterInventorySlotModel : InventorySlotModel<CharacterInventoryItemModel>
{
	internal static CharacterInventorySlotModel FromDomain(int slot, InventoryItem? item)
	{
		return new CharacterInventorySlotModel
		{
			Slot = slot,
			Item = item is null ? null : CharacterInventoryItemModel.FromDomain(item)
		};
	}
}
