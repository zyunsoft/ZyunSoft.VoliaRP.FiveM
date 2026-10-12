using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Owners;

/// <summary>
/// Числовий тип власника інвентаря.
/// </summary>
public readonly record struct InventoryOwnerType
{
	/// <summary>
	/// Створює тип власника інвентаря.
	/// </summary>
	/// <param name="value">Унікальний додатний код типу власника.</param>
	/// <exception cref="InventoryOwnerTypeInvalidException">Код не є додатним.</exception>
	public InventoryOwnerType(int value)
	{
		if (value <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення типу власника.
	/// </summary>
	public int Value { get; }
}
