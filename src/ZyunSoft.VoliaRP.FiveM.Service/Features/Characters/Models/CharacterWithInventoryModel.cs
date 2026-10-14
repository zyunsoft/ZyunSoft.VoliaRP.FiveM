using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>
/// Модель персонажа з активним аутфітом і повним деревом його інвентаря для сервера FiveM.
/// </summary>
public sealed record CharacterWithInventoryModel : CharacterModel
{
	private CharacterWithInventoryModel(
		CharacterModel character,
		ClothingOutfitModel outfit,
		CharacterInventoryModel inventory)
		: base(character)
	{
		Outfit = outfit;
		Inventory = inventory;
	}

	/// <summary>Активний аутфіт у форматі, який уже використовує Lua для застосування одягу.</summary>
	public ClothingOutfitModel Outfit { get; init; }

	/// <summary>Усі зайняті слоти персонажа та вкладені предмети.</summary>
	public CharacterInventoryModel Inventory { get; init; }

	internal static CharacterWithInventoryModel CreateFromDomain(
		Character character,
		DateTimeOffset now,
		InventoryItemModelFactory inventoryItemModelFactory)
	{
		ArgumentNullException.ThrowIfNull(character);
		ArgumentNullException.ThrowIfNull(inventoryItemModelFactory);

		return new CharacterWithInventoryModel(
			FromDomain(character, now),
			ClothingOutfitModel.FromDomain(character.GetOutfit()),
			CharacterInventoryModel.FromDomain(character, inventoryItemModelFactory));
	}
}
