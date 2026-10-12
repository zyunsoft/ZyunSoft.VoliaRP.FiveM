using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Persistence;

/// <summary>
/// Рядок persistence-рівня для outfit-предмета.
/// </summary>
internal sealed class OutfitModel
{
	public long ItemId { get; init; }
	public string Name { get; init; } = string.Empty;

	internal Outfit ToDomain()
	{
		return new Outfit(new InventoryItemId(ItemId), new OutfitName(Name));
	}

	internal static OutfitModel FromDomain(Outfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		return new OutfitModel
		{
			ItemId = outfit.Id.Value,
			Name = outfit.Name.Value
		};
	}
}
