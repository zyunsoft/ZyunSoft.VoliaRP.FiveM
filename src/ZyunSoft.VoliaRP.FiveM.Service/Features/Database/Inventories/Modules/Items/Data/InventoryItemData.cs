using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

/// <summary>
/// Дані екземпляра предмета без його ідентичності.
/// </summary>
public sealed record InventoryItemData(
	InventoryItemDefinition Definition,
	long Quantity,
	OperationId CreatedByOperationId,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt)
{
	internal static InventoryItemData CreateFromOperation(
		InventoryItemDefinition definition,
		long quantity,
		InventoryOperation creationOperation)
	{
		ArgumentNullException.ThrowIfNull(definition);
		ArgumentNullException.ThrowIfNull(creationOperation);

		if (quantity <= 0 ||
			(!definition.IsStackable && quantity != 1) ||
			(definition.IsStackable && quantity > definition.MaxStackQuantity))
		{
			throw new InventoryItemQuantityInvalidException();
		}

		DateTimeOffset now = creationOperation.Data.CreatedAt;

		return new InventoryItemData(
			definition,
			quantity,
			creationOperation.Id,
			now,
			now);
	}
}
