using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;

/// <summary>Тип переносимого outfit-предмета у ядрі інвентаря.</summary>
public static class OutfitItemType
{
	/// <summary>Тип предмета комплекту одягу.</summary>
	public static InventoryItemType Value { get; } = new(InventoryCodeValues.Items.Clothing.Outfit);
}
