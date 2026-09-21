using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Quantity.Transfer.Exceptions;

public abstract class InventoryItemQuantityTransferException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemQuantityTransferException))
{
}

public sealed class InventoryItemQuantityTransferSameItemException
	: InventoryItemQuantityTransferException
{
	public InventoryItemQuantityTransferSameItemException()
		: base(
			"inventory_item_transfer_quantity_same_item",
			"InventoryItemQuantityTransferSameItem",
			"Джерельний і цільовий предмети мають бути різними.")
	{
	}
}
