using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Глобальний числовий тип предмета інвентаря.
/// </summary>
public readonly record struct InventoryItemType
{
	/// <summary>
	/// Створює тип предмета.
	/// </summary>
	/// <param name="value">Унікальний додатний код типу предмета.</param>
	/// <exception cref="InventoryItemTypeInvalidException">Код не є додатним.</exception>
	public InventoryItemType(int value)
	{
		if (value <= 0)
		{
			throw new InventoryItemTypeInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення типу предмета.
	/// </summary>
	public int Value { get; }
}
