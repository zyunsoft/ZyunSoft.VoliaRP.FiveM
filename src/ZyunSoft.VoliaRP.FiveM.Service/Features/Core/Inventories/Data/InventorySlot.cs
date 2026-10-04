using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Позиція предмета у слотованому інвентарі. Нумерація починається з одиниці.
/// </summary>
public readonly record struct InventorySlot
{
	/// <summary>
	/// Створює позицію предмета.
	/// </summary>
	/// <param name="value">Номер слота, починаючи з одиниці.</param>
	/// <exception cref="InventorySlotInvalidException">Номер слота не є додатним.</exception>
	public InventorySlot(int value)
	{
		if (value <= 0)
		{
			throw new InventorySlotInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Номер слота.
	/// </summary>
	public int Value { get; }
}
