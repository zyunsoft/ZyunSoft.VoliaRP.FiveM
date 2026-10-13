using ClothingItem = ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Clothing;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Предмет одягу з кодом і типом відповідного слота.</summary>
public sealed record CharacterInventoryClothingItemModel : CharacterInventoryItemModel
{
	private CharacterInventoryClothingItemModel(
		Guid id,
		int quantity,
		long weightGrams,
		string code,
		short clothingType)
		: base(id, quantity, weightGrams)
	{
		Code = code;
		ClothingType = clothingType;
	}

	public string Code { get; }

	public short ClothingType { get; }

	internal static CharacterInventoryClothingItemModel FromDomain(ClothingItem clothing)
	{
		ArgumentNullException.ThrowIfNull(clothing);

		return new CharacterInventoryClothingItemModel(
			clothing.Id,
			clothing.Quantity,
			clothing.Weight.Grams,
			clothing.Code.Value,
			(short)clothing.Type);
	}
}
