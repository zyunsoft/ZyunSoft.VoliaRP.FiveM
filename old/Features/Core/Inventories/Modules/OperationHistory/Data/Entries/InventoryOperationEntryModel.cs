using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;

/// <summary>
/// Рядок участі предмета в операції у persistence-рівні.
/// </summary>
internal sealed class InventoryOperationEntryModel
{
	public required Guid OperationId { get; init; }

	public required long ItemInstanceId { get; init; }
	public required short OwnerType { get; init; }
	public required long OwnerId { get; init; }
	public required short InventoryType { get; init; }

	public required short Direction { get; init; }

	public required short Reason { get; init; }

	public required long Quantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryOperationEntry ToDomain()
	{
		return new InventoryOperationEntry(
			new OperationId(OperationId),
			new ItemInstanceId(ItemInstanceId),
			new InventoryId(
				new InventoryOwnerType(OwnerType),
				OwnerId,
				new InventoryType(InventoryType)),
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
			OwnerType = item.InventoryId.OwnerType.Value,
			OwnerId = item.InventoryId.OwnerId,
			InventoryType = item.InventoryId.Type.Value,
			Direction = (short)item.Direction,
			Reason = (short)item.Reason,
			Quantity = item.Quantity,
			CreatedAt = item.CreatedAt
		};
	}
}
