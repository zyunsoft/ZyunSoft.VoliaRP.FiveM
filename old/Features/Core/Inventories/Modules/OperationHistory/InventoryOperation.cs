using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;

/// <summary>
/// Агрегат операції над предметами.
/// </summary>
public sealed class InventoryOperation
{
	public static InventoryOperation Create(
		InventoryOperationType type,
		InventoryOperationContext operationContext)
	{
		ArgumentNullException.ThrowIfNull(operationContext);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new InventoryOperation(
			new OperationId(Guid.NewGuid()),
			new InventoryOperationData(
				type,
				operationContext,
				now,
				[],
				[]));
	}

	internal InventoryOperation(OperationId id, InventoryOperationData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		Id = id;
		Data = data;
	}

	/// <summary>
	/// Ідентифікатор операції.
	/// </summary>
	public OperationId Id { get; }

	/// <summary>
	/// Дані операції.
	/// </summary>
	public InventoryOperationData Data { get; private set; }

	internal InventoryOperationEntry CreateEntry(
		InventoryItem item,
		InventoryId inventoryId,
		InventoryOperationEntryDirection direction = InventoryOperationEntryDirection.Increase,
		InventoryOperationEntryReason reason = InventoryOperationEntryReason.Transfer,
		long? quantity = null)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryOperationEntry(
			Id,
			item.Id,
			inventoryId,
			direction,
			reason,
			quantity ?? item.Data.Quantity,
			Data.CreatedAt);
	}

	internal InventoryItemTransfer CreateTransfer(
		InventoryItem item,
		InventoryId from,
		InventoryId to,
		InventoryItemTransferReason reason,
		long? quantity = null)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryItemTransfer(
			new InventoryItemTransferId(Guid.NewGuid()),
			Id,
			item.Id,
			quantity ?? item.Data.Quantity,
			from,
			to,
			reason,
			Data.CreatedAt);
	}

	internal void AddEntry(InventoryOperationEntry entry)
	{
		ArgumentNullException.ThrowIfNull(entry);

		Data = Data with { Entries = [.. Data.Entries, entry] };
	}

	internal void AddTransfer(InventoryItemTransfer transfer)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		Data = Data with { Transfers = [.. Data.Transfers, transfer] };
	}
}
