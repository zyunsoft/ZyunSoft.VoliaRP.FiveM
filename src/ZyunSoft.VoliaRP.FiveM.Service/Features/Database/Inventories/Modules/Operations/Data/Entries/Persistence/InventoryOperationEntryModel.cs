using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries.Persistence;

/// <summary>
/// Рядок участі предмета в операції у persistence-рівні.
/// </summary>
internal sealed class InventoryOperationEntryModel
{
	public required Guid OperationId { get; init; }

	public required long ItemInstanceId { get; init; }

	public required short Direction { get; init; }

	public required short Reason { get; init; }

	public required int Quantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryOperationEntry ToDomain()
	{
		return new InventoryOperationEntry(
			new OperationId(OperationId),
			new ItemInstanceId(ItemInstanceId),
			(InventoryOperationEntryDirection)Direction,
			(InventoryOperationEntryReason)Reason,
			Quantity,
			CreatedAt);
	}

	internal static InventoryOperationEntryModel FromDomain(InventoryOperationEntry item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryOperationEntryModel
		{
			OperationId = item.OperationId.Value,
			ItemInstanceId = item.ItemInstanceId.Value,
			Direction = (short)item.Direction,
			Reason = (short)item.Reason,
			Quantity = item.Quantity,
			CreatedAt = item.CreatedAt
		};
	}
}
