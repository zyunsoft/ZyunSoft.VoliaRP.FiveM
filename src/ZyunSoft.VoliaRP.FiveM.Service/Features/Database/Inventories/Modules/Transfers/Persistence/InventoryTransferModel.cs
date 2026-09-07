using ZyunSoft.VoliaRP.FiveM.Service.Common.Enums.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfers.Persistence;

/// <summary>
/// Рядок переміщення предмета у persistence-рівні.
/// </summary>
internal sealed class InventoryTransferModel
{
	public required Guid Id { get; init; }

	public required Guid InventoryOperationId { get; init; }

	public required long InventoryItemInstanceId { get; init; }

	public required int Quantity { get; init; }

	public required short FromOwnerType { get; init; }

	public required long FromOwnerId { get; init; }

	public required short FromInventoryType { get; init; }

	public required short ToOwnerType { get; init; }

	public required long ToOwnerId { get; init; }

	public required short ToInventoryType { get; init; }

	public required short Reason { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryTransfer ToDomain()
	{
		return new InventoryTransfer(
			new InventoryTransferId(Id),
			new InventoryOperationId(InventoryOperationId),
			new InventoryItemInstanceId(InventoryItemInstanceId),
			Quantity,
			new InventoryId(
				(InventoryOwnerType)FromOwnerType,
				FromOwnerId,
				(InventoryType)FromInventoryType),
			new InventoryId(
				(InventoryOwnerType)ToOwnerType,
				ToOwnerId,
				(InventoryType)ToInventoryType),
			Reason,
			CreatedAt);
	}

	internal static InventoryTransferModel FromDomain(InventoryTransfer transfer)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		return new InventoryTransferModel
		{
			Id = transfer.Id.Value,
			InventoryOperationId = transfer.InventoryOperationId.Value,
			InventoryItemInstanceId = transfer.InventoryItemInstanceId.Value,
			Quantity = transfer.Quantity,
			FromOwnerType = (short)transfer.From.OwnerType,
			FromOwnerId = transfer.From.OwnerId,
			FromInventoryType = (short)transfer.From.Type,
			ToOwnerType = (short)transfer.To.OwnerType,
			ToOwnerId = transfer.To.OwnerId,
			ToInventoryType = (short)transfer.To.Type,
			Reason = transfer.Reason,
			CreatedAt = transfer.CreatedAt
		};
	}
}
