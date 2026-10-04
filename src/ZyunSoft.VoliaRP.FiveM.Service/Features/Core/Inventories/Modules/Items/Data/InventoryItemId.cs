using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

/// <summary>
/// Ідентифікатор конкретного предмета інвентаря.
/// </summary>
public readonly record struct InventoryItemId
{
	/// <summary>
	/// Створює ідентифікатор предмета.
	/// </summary>
	/// <param name="value">Додатний ідентифікатор.</param>
	/// <exception cref="InventoryItemIdInvalidException">Ідентифікатор не є додатним.</exception>
	public InventoryItemId(long value)
	{
		if (value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Числове значення ідентифікатора.
	/// </summary>
	public long Value { get; }
}
