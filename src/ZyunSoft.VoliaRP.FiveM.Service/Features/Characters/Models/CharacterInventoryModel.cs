using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

/// <summary>Повний вміст інвентаря персонажа для серверного Lua.</summary>
public sealed record CharacterInventoryModel : InventoryModel
{
	/// <summary>Екіпірований рюкзак або <see langword="null"/>, якщо його немає.</summary>
	public InventorySlotModel<InventoryItemModel>? Backpack { get; init; }

	/// <summary>Слот вдягненої лінзи або <see langword="null"/>, якщо його не зайнято.</summary>
	public InventorySlotModel<InventoryItemModel>? Lens { get; init; }

	/// <summary>Екіпірований предмет або <see langword="null"/>, якщо слот порожній.</summary>
	public InventorySlotModel<InventoryItemModel>? EquippedItem { get; init; }

	/// <summary>Усі хотслоти, включно з вільними.</summary>
	public IReadOnlyList<InventorySlotModel<InventoryItemModel>> HotSlots { get; init; } = [];

	/// <summary>Усі слоти кишень, включно з вільними.</summary>
	public IReadOnlyList<InventorySlotModel<InventoryItemModel>> Pockets { get; init; } = [];

	internal static CharacterInventoryModel FromDomain(
		Character character,
		InventoryItemModelFactory factory)
	{
		ArgumentNullException.ThrowIfNull(character);
		ArgumentNullException.ThrowIfNull(factory);

		return new CharacterInventoryModel
		{
			WeightGrams = character.ContentsWeight.Grams,
			MaximumWeightGrams = character.MaximumWeight?.Grams,
			Backpack = character.GetItem(Character.BackpackSlot) is { } backpack
				? factory.MapSlot(Character.BackpackSlot, backpack)
				: null,
			Lens = character.GetLens() is { } lens
				? factory.MapSlot(Character.LensSlot, lens)
				: null,
			EquippedItem = character.GetEquippedItem() is { } equippedItem
				? factory.MapSlot(Character.EquippedItemSlot, equippedItem)
				: null,
			HotSlots = factory.MapSlots(
				character,
				[
					Character.HotSlot1,
					Character.HotSlot2,
					Character.HotSlot3,
					Character.HotSlot4,
					Character.HotSlot5
				]),
			Pockets = factory.MapSlots(
				character,
				Enumerable.Range(Character.FirstPocketSlot, Character.PocketSlotCount))
		};
	}
}
