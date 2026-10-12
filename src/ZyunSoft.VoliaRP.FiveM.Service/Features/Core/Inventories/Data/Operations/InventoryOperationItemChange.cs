using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Фіксує попередній і новий стан предмета в межах однієї дії.
/// </summary>
public readonly record struct InventoryOperationItemChange
{
	/// <summary>Створює запис про зміну розміщення предмета.</summary>
	public InventoryOperationItemChange(
		Guid itemId,
		Guid? fromInventoryId,
		int? fromSlot,
		int? fromQuantity,
		InventoryWeight? fromWeight,
		Guid? toInventoryId,
		int? toSlot,
		int? toQuantity,
		InventoryWeight? toWeight)
	{
		ItemId = itemId;
		FromInventoryId = fromInventoryId;
		FromSlot = fromSlot;
		FromQuantity = fromQuantity;
		FromWeight = fromWeight;
		ToInventoryId = toInventoryId;
		ToSlot = toSlot;
		ToQuantity = toQuantity;
		ToWeight = toWeight;
		EnsureValid();
	}

	/// <summary>Ідентифікатор предмета.</summary>
	public Guid ItemId { get; }

	/// <summary>Ідентифікатор попереднього інвентаря або <see langword="null"/> для створення.</summary>
	public Guid? FromInventoryId { get; }

	/// <summary>Попередній слот.</summary>
	public int? FromSlot { get; }

	/// <summary>Попередня кількість предметів у стеку.</summary>
	public int? FromQuantity { get; }

	/// <summary>Вага предмета до зміни.</summary>
	public InventoryWeight? FromWeight { get; }

	/// <summary>Ідентифікатор нового інвентаря або <see langword="null"/> для вилучення.</summary>
	public Guid? ToInventoryId { get; }

	/// <summary>Новий слот.</summary>
	public int? ToSlot { get; }

	/// <summary>Нова кількість предметів у стеку.</summary>
	public int? ToQuantity { get; }

	/// <summary>Вага предмета після зміни.</summary>
	public InventoryWeight? ToWeight { get; }

	/// <summary>Перевіряє коректність обох станів розміщення.</summary>
	public void EnsureValid()
	{
		if (ItemId == Guid.Empty
			|| (FromInventoryId is null && ToInventoryId is null)
			|| !IsValidLocation(FromInventoryId, FromSlot, FromQuantity, FromWeight)
			|| !IsValidLocation(ToInventoryId, ToSlot, ToQuantity, ToWeight))
		{
			throw new InventoryOperationItemChangeInvalidException();
		}
	}

	private static bool IsValidLocation(
		Guid? inventoryId,
		int? slot,
		int? quantity,
		InventoryWeight? weight)
	{
		return inventoryId is null
			? slot is null && quantity is null && weight is null
			: inventoryId != Guid.Empty && slot is > 0 && quantity is > 0 && weight is not null;
	}
}
