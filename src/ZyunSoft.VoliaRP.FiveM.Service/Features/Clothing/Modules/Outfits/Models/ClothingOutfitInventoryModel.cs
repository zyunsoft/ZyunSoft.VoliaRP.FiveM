using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Models;

/// <summary>Модель аутфіта як предмета інвентаря з типізованими слотами одягу.</summary>
public sealed record ClothingOutfitInventoryModel : InventoryItemModel
{
	public string Name { get; init; } = string.Empty;

	public IReadOnlyList<InventorySlotModel<InventoryItemModel>> Slots { get; init; } = [];

	internal static ClothingOutfitInventoryModel FromDomain(
		ClothingOutfit outfit,
		InventoryItemModelFactory factory)
	{
		ArgumentNullException.ThrowIfNull(outfit);
		ArgumentNullException.ThrowIfNull(factory);

		return new ClothingOutfitInventoryModel
		{
			Name = outfit.Name.Value,
			Slots = factory.MapSlots(
				outfit,
				Enum.GetValues<ClothingType>().Select(static type => (int)type))
		};
	}
}
