using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Числовий тип інвентаря в межах типу власника.
/// </summary>
public readonly record struct InventoryType
{
	/// <summary>
	/// Створює тип інвентаря.
	/// </summary>
	/// <param name="value">Унікальний додатний код інвентаря для відповідного власника.</param>
	/// <exception cref="InventoryTypeInvalidException">Код не є додатним.</exception>
	public InventoryType(int value)
	{
		if (value <= 0)
		{
			throw new InventoryTypeInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення типу інвентаря.
	/// </summary>
	public int Value { get; }
}
