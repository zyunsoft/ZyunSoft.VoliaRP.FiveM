using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Quantity.Transfer.Exceptions;

public abstract class InventoryItemTransferQuantityException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemTransferQuantityException))
{
}

public sealed class InventoryItemTransferQuantitySameItemException
	: InventoryItemTransferQuantityException
{
	public InventoryItemTransferQuantitySameItemException()
		: base(
			"inventory_item_transfer_quantity_same_item",
			"InventoryItemTransferQuantitySameItem",
			"Джерельний і цільовий предмети мають бути різними.")
	{
	}
}
