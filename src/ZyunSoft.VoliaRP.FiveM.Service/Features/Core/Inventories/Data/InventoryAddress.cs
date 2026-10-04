using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Owners;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Адреса інвентаря: тип і ключ власника разом із типом інвентаря.
/// </summary>
public readonly record struct InventoryAddress
{
	/// <summary>
	/// Створює адресу інвентаря.
	/// </summary>
	/// <param name="ownerType">Тип власника інвентаря.</param>
	/// <param name="ownerKey">Типізований ключ сутності-власника.</param>
	/// <param name="inventoryType">Тип інвентаря.</param>
	/// <exception cref="InventoryOwnerTypeInvalidException">Тип власника некоректний.</exception>
	/// <exception cref="InventoryEntityKeyInvalidException">Ключ власника некоректний.</exception>
	/// <exception cref="InventoryTypeInvalidException">Тип інвентаря некоректний.</exception>
	public InventoryAddress(
		InventoryOwnerType ownerType,
		InventoryEntityKey ownerKey,
		InventoryType inventoryType)
	{
		if (ownerType.Value <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		if (!ownerKey.IsValid)
		{
			throw new InventoryEntityKeyInvalidException();
		}

		if (inventoryType.Value <= 0)
		{
			throw new InventoryTypeInvalidException();
		}

		OwnerType = ownerType;
		OwnerKey = ownerKey;
		InventoryType = inventoryType;
	}

	/// <summary>Створює адресу вкладеного інвентаря, власником якого є предмет.</summary>
	public static InventoryAddress ForItem(InventoryItemId itemId, InventoryType inventoryType)
	{
		if (itemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		return new InventoryAddress(
			new InventoryOwnerType(InventoryCodeValues.OwnerTypes.Item),
			InventoryEntityKey.FromId(itemId.Value),
			inventoryType);
	}

	/// <summary>
	/// Тип власника.
	/// </summary>
	public InventoryOwnerType OwnerType { get; }

	/// <summary>
	/// Типізована ідентичність власника.
	/// </summary>
	public InventoryEntityKey OwnerKey { get; }

	/// <summary>
	/// Тип інвентаря.
	/// </summary>
	public InventoryType InventoryType { get; }
}
