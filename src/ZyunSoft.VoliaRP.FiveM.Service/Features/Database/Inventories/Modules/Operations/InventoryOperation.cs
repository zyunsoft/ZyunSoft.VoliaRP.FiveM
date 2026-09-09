using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Transfers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

/// <summary>
/// Агрегат операції над предметами.
/// </summary>
public sealed class InventoryOperation
{
	public static InventoryOperation Create(
		InventoryOperationType type,
		InventoryOperationSourceType sourceType,
		long sourceId,
		InventoryOperationActorType actorType,
		long actorId)
	{
		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new InventoryOperation(
			new OperationId(Guid.NewGuid()),
			new InventoryOperationData(
				type,
				sourceType,
				sourceId,
				actorType,
				actorId,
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
		InventoryOperationEntryDirection direction = InventoryOperationEntryDirection.Increase,
		InventoryOperationEntryReason reason = InventoryOperationEntryReason.Transfer,
		int? quantity = null)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryOperationEntry(
			Id,
			item.Id,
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
		int? quantity = null)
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
