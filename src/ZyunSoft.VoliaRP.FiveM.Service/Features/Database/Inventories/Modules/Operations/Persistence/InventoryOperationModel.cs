using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Entries.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfers.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Persistence;

/// <summary>
/// Рядок операції у persistence-рівні.
/// </summary>
internal sealed class InventoryOperationModel
{
	public required Guid Id { get; init; }

	public required short Type { get; init; }

	public short? SourceType { get; init; }

	public long? SourceId { get; init; }

	public short? ActorType { get; init; }

	public long? ActorId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryOperation ToDomain(
		IReadOnlyList<InventoryOperationEntryModel> entries,
		IReadOnlyList<InventoryTransferModel> transfers)
	{
		ArgumentNullException.ThrowIfNull(entries);
		ArgumentNullException.ThrowIfNull(transfers);

		return new InventoryOperation(
			new InventoryOperationId(Id),
			Type,
			SourceType,
			SourceId,
			ActorType,
			ActorId,
			CreatedAt,
			[.. entries.Select(static entry => entry.ToDomain())],
			[.. transfers.Select(static transfer => transfer.ToDomain())]);
	}

	internal static InventoryOperationModel FromDomain(InventoryOperation operation)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return new InventoryOperationModel
		{
			Id = operation.Id.Value,
			Type = operation.Type,
			SourceType = operation.SourceType,
			SourceId = operation.SourceId,
			ActorType = operation.ActorType,
			ActorId = operation.ActorId,
			CreatedAt = operation.CreatedAt
		};
	}
}
