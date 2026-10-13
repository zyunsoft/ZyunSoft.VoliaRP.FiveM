using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Аутфіт-предмет із назвою та переліком типізованих слотів одягу.</summary>
public sealed record CharacterInventoryOutfitItemModel : CharacterInventoryItemModel
{
	private CharacterInventoryOutfitItemModel(
		Guid id,
		int quantity,
		long weightGrams,
		string name,
		IReadOnlyList<CharacterInventorySlotModel> slots)
		: base(id, quantity, weightGrams)
	{
		Name = name;
		Slots = slots;
	}

	public string Name { get; }

	public IReadOnlyList<CharacterInventorySlotModel> Slots { get; }

	internal static CharacterInventoryOutfitItemModel FromDomain(ClothingOutfit outfit)
	{
		ArgumentNullException.ThrowIfNull(outfit);

		return new CharacterInventoryOutfitItemModel(
			outfit.Id,
			outfit.Quantity,
			outfit.Weight.Grams,
			outfit.Name.Value,
			MapSlots(outfit, Enum.GetValues<ClothingType>().Select(static type => (int)type)));
	}
}
