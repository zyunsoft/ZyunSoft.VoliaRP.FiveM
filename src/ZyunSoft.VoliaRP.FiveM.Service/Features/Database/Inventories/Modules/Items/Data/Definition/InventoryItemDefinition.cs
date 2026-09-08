using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

/// <summary>
/// Каталожне визначення предмета.
/// </summary>
public sealed class InventoryItemDefinition
{
	internal InventoryItemDefinition(
		InventoryItemDefinitionId id,
		string code,
		InventoryItemType type,
		long unitWeightGrams,
		bool isStackable,
		int maxStackQuantity,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		Id = id;
		Code = code;
		Type = type;
		UnitWeightGrams = unitWeightGrams;
		IsStackable = isStackable;
		MaxStackQuantity = maxStackQuantity;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
	}

	/// <summary>
	/// Ідентифікатор визначення предмета.
	/// </summary>
	public InventoryItemDefinitionId Id { get; }

	/// <summary>
	/// Код визначення предмета.
	/// </summary>
	public string Code { get; }

	/// <summary>
	/// Тип предмета.
	/// </summary>
	public InventoryItemType Type { get; }

	/// <summary>
	/// Вага однієї одиниці предмета в грамах.
	/// </summary>
	public long UnitWeightGrams { get; }

	/// <summary>
	/// Чи можна складати предмет у стоси.
	/// </summary>
	public bool IsStackable { get; }

	/// <summary>
	/// Максимальна кількість предметів у стосі.
	/// </summary>
	public int MaxStackQuantity { get; }

	/// <summary>
	/// Час створення визначення предмета.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни визначення предмета.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; }

}
