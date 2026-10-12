namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

/// <summary>
/// Коди змін предметів, що записуються в історію інвентаря.
/// </summary>
public static class InventoryOperationTypeCodes
{
	/// <summary>Створення предмета.</summary>
	public const short ItemCreation = 1;

	/// <summary>Переміщення предмета між інвентарями або слотами.</summary>
	public const short ItemMovement = 2;

	/// <summary>Вилучення предмета з інвентаря.</summary>
	public const short ItemRemoval = 3;

	/// <summary>Зміна даних предмета, що впливає на його стан або вагу.</summary>
	public const short ItemChange = 4;

	/// <summary>Розділення стека предмета на два стеки.</summary>
	public const short ItemSplit = 5;

	/// <summary>Об'єднання кількості двох сумісних стеків.</summary>
	public const short ItemMerge = 6;
}
