using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

/// <summary>
/// Предмет-комплект одягу, який володіє окремим типізованим інвентарем речей.
/// </summary>
public sealed class Outfit : InventoryItem
{
	/// <summary>
	/// Створює комплект із постійним ідентифікатором предмета.
	/// </summary>
	/// <param name="id">Ідентифікатор предмета комплекту.</param>
	/// <param name="name">Назва комплекту.</param>
	public Outfit(InventoryItemId id, OutfitName name)
		: base(id, OutfitItemType.Value)
	{
		if (string.IsNullOrWhiteSpace(name.Value))
		{
			throw new OutfitNameInvalidException();
		}

		Name = name;
		GarmentsInventory = new OutfitInventory(id);
	}

	/// <summary>
	/// Назва комплекту.
	/// </summary>
	public OutfitName Name { get; }

	/// <summary>
	/// Інвентар речей, що належать цьому комплекту.
	/// </summary>
	public OutfitInventory GarmentsInventory { get; }
}
