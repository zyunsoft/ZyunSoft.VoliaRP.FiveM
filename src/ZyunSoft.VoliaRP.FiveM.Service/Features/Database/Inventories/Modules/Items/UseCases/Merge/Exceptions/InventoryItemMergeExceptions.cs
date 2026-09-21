using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Merge.Exceptions;

public abstract class InventoryItemMergeException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemMergeException));

public sealed class InventoryItemMergeSameItemException : InventoryItemMergeException
{
	public InventoryItemMergeSameItemException()
		: base(
			"inventory_merge_same_item",
			"InventoryItemMergeSameItem",
			"Джерельний і цільовий предмети мають бути різними.")
	{
	}
}
