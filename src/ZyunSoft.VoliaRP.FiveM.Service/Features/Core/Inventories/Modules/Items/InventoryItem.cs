
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;

/// <summary>
/// Базова ідентичність конкретного предмета, яку використовує ядро інвентаря.
/// </summary>
public abstract class InventoryItem
{
	/// <summary>
	/// Створює предмет із його постійною ідентичністю та типом.
	/// </summary>
	/// <param name="id">Ідентифікатор предмета.</param>
	/// <param name="type">Зареєстрований тип предмета.</param>
	/// <exception cref="InventoryItemIdInvalidException">Ідентифікатор не є додатним.</exception>
	/// <exception cref="InventoryItemTypeInvalidException">Тип предмета некоректний.</exception>
	protected InventoryItem(InventoryItemId id, InventoryItemType type)
	{
		if (id.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		if (type.Value <= 0)
		{
			throw new InventoryItemTypeInvalidException();
		}

		Id = id;
		Type = type;
	}

	/// <summary>
	/// Ідентифікатор предмета.
	/// </summary>
	public InventoryItemId Id { get; }

	/// <summary>
	/// Тип предмета, специфічний для фічі, яка ним володіє.
	/// </summary>
	public InventoryItemType Type { get; }
}
