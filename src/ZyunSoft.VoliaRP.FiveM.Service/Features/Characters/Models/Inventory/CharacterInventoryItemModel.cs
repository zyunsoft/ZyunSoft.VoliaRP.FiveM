using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

using ClothingItem = ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Clothing;
using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Базова модель предмета персонажа з конкретними типами для різних видів предметів.</summary>
[JsonPolymorphic(TypeDiscriminatorPropertyName = "kind")]
[JsonDerivedType(typeof(CharacterInventoryClothingItemModel), "clothing")]
[JsonDerivedType(typeof(CharacterInventoryOutfitItemModel), "outfit")]
[JsonDerivedType(typeof(CharacterInventoryBackpackItemModel), "backpack")]
public abstract record CharacterInventoryItemModel : InventoryItemModel
{
	protected CharacterInventoryItemModel(Guid id, int quantity, long weightGrams)
	{
		Id = id;
		Quantity = quantity;
		WeightGrams = weightGrams;
	}

	internal static CharacterInventoryItemModel FromDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return item switch
		{
			ClothingBackpack backpack => CharacterInventoryBackpackItemModel.FromDomain(backpack),
			ClothingOutfit outfit => CharacterInventoryOutfitItemModel.FromDomain(outfit),
			ClothingItem clothing => CharacterInventoryClothingItemModel.FromDomain(clothing),
			_ => throw new ArgumentOutOfRangeException(
				nameof(item),
				item.GetType(),
				"Для цього типу предмета персонажа не визначено модель відповіді.")
		};
	}

	internal static IReadOnlyList<CharacterInventorySlotModel> MapSlots(
		InventoryAggregate inventory,
		IEnumerable<int> slots)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		ArgumentNullException.ThrowIfNull(slots);

		return [.. slots.Select(slot => CharacterInventorySlotModel.FromDomain(slot, inventory.GetItem(slot)))];
	}
}
