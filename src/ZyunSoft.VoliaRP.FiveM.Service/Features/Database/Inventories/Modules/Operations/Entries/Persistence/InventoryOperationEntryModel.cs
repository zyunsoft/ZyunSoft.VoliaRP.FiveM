using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Entries.Persistence;

/// <summary>
/// Рядок участі предмета в операції у persistence-рівні.
/// </summary>
internal sealed class InventoryOperationEntryModel
{
	public required Guid InventoryOperationId { get; init; }

	public required long InventoryItemInstanceId { get; init; }

	public required short Direction { get; init; }

	public required int Quantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryOperationEntry ToDomain()
	{
		return new InventoryOperationEntry(
			new InventoryOperationId(InventoryOperationId),
			new InventoryItemInstanceId(InventoryItemInstanceId),
			Direction,
			Quantity,
			CreatedAt);
	}

	internal static InventoryOperationEntryModel FromDomain(InventoryOperationEntry item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryOperationEntryModel
		{
			InventoryOperationId = item.InventoryOperationId.Value,
			InventoryItemInstanceId = item.InventoryItemInstanceId.Value,
			Direction = item.Direction,
			Quantity = item.Quantity,
			CreatedAt = item.CreatedAt
		};
	}
}
