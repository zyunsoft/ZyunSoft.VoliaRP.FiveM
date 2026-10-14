using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Models;

/// <summary>Модель рюкзака-предмета з його вкладеними слотами.</summary>
public sealed record ClothingBackpackInventoryModel : InventoryItemModel
{
	public string Code { get; init; } = string.Empty;

	public short BackpackType { get; init; }

	public int SlotCount { get; init; }

	public long MaximumWeightGrams { get; init; }

	public IReadOnlyList<InventorySlotModel<InventoryItemModel>> Slots { get; init; } = [];

	internal static ClothingBackpackInventoryModel FromDomain(
		ClothingBackpack backpack,
		InventoryItemModelFactory factory)
	{
		ArgumentNullException.ThrowIfNull(backpack);
		ArgumentNullException.ThrowIfNull(factory);

		return new ClothingBackpackInventoryModel
		{
			Code = backpack.Code.Value,
			BackpackType = (short)backpack.Type,
			SlotCount = backpack.SlotCount,
			MaximumWeightGrams = backpack.MaximumWeight!.Value.Grams,
			Slots = factory.MapSlots(backpack, Enumerable.Range(1, backpack.SlotCount))
		};
	}
}
