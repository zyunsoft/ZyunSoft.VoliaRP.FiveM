using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;

/// <summary>
/// Рядок операції у persistence-рівні.
/// </summary>
internal sealed class InventoryOperationModel
{
	public required Guid Id { get; init; }

	public required short Type { get; init; }

	public required short SourceType { get; init; }

	public required long SourceId { get; init; }

	public required short ActorType { get; init; }

	public required long ActorId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal InventoryOperation ToDomain(
		IReadOnlyList<InventoryOperationEntryModel> entries,
		IReadOnlyList<InventoryItemTransferModel> transfers)
	{
		ArgumentNullException.ThrowIfNull(entries);
		ArgumentNullException.ThrowIfNull(transfers);

		InventoryOperationData data = new(
			(InventoryOperationType)Type,
			new InventoryOperationContext(
				new InventoryOperationSourceType(SourceType),
				SourceId,
				new InventoryOperationActorType(ActorType),
				ActorId),
			CreatedAt,
			[.. entries.Select(static entry => entry.ToDomain())],
			[.. transfers.Select(static transfer => transfer.ToDomain())]);

		return new InventoryOperation(new OperationId(Id), data);
	}

	internal static InventoryOperationModel FromDomain(InventoryOperation operation)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return new InventoryOperationModel
		{
			Id = operation.Id.Value,
			Type = (short)operation.Data.Type,
			SourceType = operation.Data.Context.SourceType.Value,
			SourceId = operation.Data.Context.SourceId,
			ActorType = operation.Data.Context.ActorType.Value,
			ActorId = operation.Data.Context.ActorId,
			CreatedAt = operation.Data.CreatedAt
		};
	}
}
