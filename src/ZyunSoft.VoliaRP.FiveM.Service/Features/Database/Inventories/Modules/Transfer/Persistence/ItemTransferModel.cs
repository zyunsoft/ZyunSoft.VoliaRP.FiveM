using ZyunSoft.VoliaRP.FiveM.Service.Common.Enums.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Transfer;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer.Persistence;

/// <summary>
/// Рядок переміщення предмета у persistence-рівні.
/// </summary>
internal sealed class ItemTransferModel
{
	public required Guid Id { get; init; }

	public required Guid OperationId { get; init; }

	public required long ItemInstanceId { get; init; }

	public required int Quantity { get; init; }

	public required short FromOwnerType { get; init; }

	public required long FromOwnerId { get; init; }

	public required short FromInventoryType { get; init; }

	public required short ToOwnerType { get; init; }

	public required long ToOwnerId { get; init; }

	public required short ToInventoryType { get; init; }

	public required short Reason { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal ItemTransfer ToDomain()
	{
		return new ItemTransfer(
			new ItemTransferId(Id),
			new ItemOperationId(OperationId),
			new ItemInstanceId(ItemInstanceId),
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

	internal static ItemTransferModel FromDomain(ItemTransfer transfer)
	{
		ArgumentNullException.ThrowIfNull(transfer);

		return new ItemTransferModel
		{
			Id = transfer.Id.Value,
			OperationId = transfer.OperationId.Value,
			ItemInstanceId = transfer.ItemInstanceId.Value,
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
