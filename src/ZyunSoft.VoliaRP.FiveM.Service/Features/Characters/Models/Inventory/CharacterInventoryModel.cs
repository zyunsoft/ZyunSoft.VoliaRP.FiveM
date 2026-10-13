using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Повний вміст інвентаря персонажа для серверного Lua.</summary>
public sealed record CharacterInventoryModel : InventoryModel
{
	/// <summary>Екіпірований рюкзак або <see langword="null"/>, якщо його немає.</summary>
	public CharacterInventorySlotModel? Backpack { get; init; }

	/// <summary>Екіпірований предмет або <see langword="null"/>, якщо слот порожній.</summary>
	public CharacterInventorySlotModel? EquippedItem { get; init; }

	/// <summary>Усі слоти кишень, включно з вільними.</summary>
	public IReadOnlyList<CharacterInventorySlotModel> Pockets { get; init; } = [];

	/// <summary>Усі хотслоти, включно з вільними.</summary>
	public IReadOnlyList<CharacterInventorySlotModel> HotSlots { get; init; } = [];

	internal static CharacterInventoryModel FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);

		return new CharacterInventoryModel
		{
			WeightGrams = character.ContentsWeight.Grams,
			MaximumWeightGrams = character.MaximumWeight?.Grams,
			Backpack = character.GetItem(Character.BackpackSlot) is { } backpack
				? CharacterInventorySlotModel.FromDomain(Character.BackpackSlot, backpack)
				: null,
			EquippedItem = character.GetEquippedItem() is { } equippedItem
				? CharacterInventorySlotModel.FromDomain(Character.EquippedItemSlot, equippedItem)
				: null,
			Pockets = MapSlots(
				character,
				Enumerable.Range(Character.FirstPocketSlot, Character.PocketSlotCount)),
			HotSlots = MapSlots(
				character,
				[
					Character.HotSlot1,
					Character.HotSlot2,
					Character.HotSlot3,
					Character.HotSlot4,
					Character.HotSlot5
				])
		};
	}

	private static IReadOnlyList<CharacterInventorySlotModel> MapSlots(Character character, IEnumerable<int> slots)
	{
		return [.. slots.Select(slot => CharacterInventorySlotModel.FromDomain(slot, character.GetItem(slot)))];
	}
}
