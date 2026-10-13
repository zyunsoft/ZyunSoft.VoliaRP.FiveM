using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models.Inventory;

/// <summary>Рюкзак-предмет із типом, місткістю та його слотами.</summary>
public sealed record CharacterInventoryBackpackItemModel : CharacterInventoryItemModel
{
	private CharacterInventoryBackpackItemModel(
		Guid id,
		int quantity,
		long weightGrams,
		string code,
		short backpackType,
		int slotCount,
		long maximumWeightGrams,
		IReadOnlyList<CharacterInventorySlotModel> slots)
		: base(id, quantity, weightGrams)
	{
		Code = code;
		BackpackType = backpackType;
		SlotCount = slotCount;
		MaximumWeightGrams = maximumWeightGrams;
		Slots = slots;
	}

	public string Code { get; }

	public short BackpackType { get; }

	public int SlotCount { get; }

	public long MaximumWeightGrams { get; }

	public IReadOnlyList<CharacterInventorySlotModel> Slots { get; }

	internal static CharacterInventoryBackpackItemModel FromDomain(ClothingBackpack backpack)
	{
		ArgumentNullException.ThrowIfNull(backpack);

		return new CharacterInventoryBackpackItemModel(
			backpack.Id,
			backpack.Quantity,
			backpack.Weight.Grams,
			backpack.Code.Value,
			(short)backpack.Type,
			backpack.SlotCount,
			backpack.MaximumWeight!.Value.Grams,
			MapSlots(backpack, Enumerable.Range(1, backpack.SlotCount)));
	}
}
