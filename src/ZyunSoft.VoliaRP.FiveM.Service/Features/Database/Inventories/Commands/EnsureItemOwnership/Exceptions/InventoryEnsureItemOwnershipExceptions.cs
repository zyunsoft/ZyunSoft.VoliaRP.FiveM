using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.EnsureItemOwnership.Exceptions;

/// <summary>
/// Базовий виняток перевірки належності предмета власнику.
/// </summary>
public abstract class InventoryEnsureItemOwnershipException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryEnsureItemOwnershipException));

/// <summary>
/// Предмет не належить вказаному власнику.
/// </summary>
public sealed class InventoryItemNotOwnedException : InventoryEnsureItemOwnershipException
{
	public InventoryItemNotOwnedException()
		: base(
			"inventory_item_not_owned",
			"InventoryItemNotOwned",
			"Предмет не належить вказаному власнику.")
	{
	}
}
