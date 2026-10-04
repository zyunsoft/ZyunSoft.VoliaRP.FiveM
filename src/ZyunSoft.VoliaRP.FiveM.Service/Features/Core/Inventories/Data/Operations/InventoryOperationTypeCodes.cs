namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Коди операцій журналу ядра інвентарів.
/// </summary>
public static class InventoryOperationTypeCodes
{
	/// <summary>
	/// Створення предмета.
	/// </summary>
	public const int ItemCreation = 1;

	/// <summary>
	/// Переміщення предмета.
	/// </summary>
	public const int ItemMovement = 2;

	/// <summary>
	/// Створення окремого екземпляра інвентаря.
	/// </summary>
	public const int InventoryCreation = 3;

	/// <summary>
	/// Зміна місткості екземпляра інвентаря.
	/// </summary>
	public const int CapacityChange = 4;
}
