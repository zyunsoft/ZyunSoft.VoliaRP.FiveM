using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership.Exceptions;

/// <summary>
/// Базовий виняток перевірки належності предмета власнику.
/// </summary>
public abstract class InventoryItemEnsureOwnershipException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemEnsureOwnershipException));

/// <summary>
/// Предмет не належить вказаному власнику.
/// </summary>
public sealed class InventoryItemNotOwnedException : InventoryItemEnsureOwnershipException
{
	public InventoryItemNotOwnedException()
		: base(
			"inventory_item_not_owned",
			"InventoryItemNotOwned",
			"Предмет не належить вказаному власнику.")
	{
	}
}
