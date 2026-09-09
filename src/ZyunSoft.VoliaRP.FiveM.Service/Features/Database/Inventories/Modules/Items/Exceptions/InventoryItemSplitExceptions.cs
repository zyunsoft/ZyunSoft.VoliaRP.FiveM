using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;

public abstract class InventoryItemSplitException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemSplitException))
{
}

public sealed class InventoryItemSplitNotStackableException : InventoryItemSplitException
{
	public InventoryItemSplitNotStackableException()
		: base(
			"inventory_item_split_not_stackable",
			"InventoryItemSplitNotStackable",
			"Цей предмет не можна розділити на стоси.")
	{
	}
}

public sealed class InventoryItemSplitQuantityInvalidException : InventoryItemSplitException
{
	public InventoryItemSplitQuantityInvalidException()
		: base(
			"inventory_item_split_quantity_invalid",
			"InventoryItemSplitQuantityInvalid",
			"Кількість предметів для нового стосу має бути меншою за поточну кількість.")
	{
	}
}
