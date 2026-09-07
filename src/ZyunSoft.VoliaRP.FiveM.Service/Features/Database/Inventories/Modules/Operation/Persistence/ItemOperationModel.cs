using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Transfer.Persistence;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Persistence;

/// <summary>
/// Рядок операції у persistence-рівні.
/// </summary>
internal sealed class ItemOperationModel
{
	public required Guid Id { get; init; }

	public required short Type { get; init; }

	public short? SourceType { get; init; }

	public long? SourceId { get; init; }

	public short? ActorType { get; init; }

	public long? ActorId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal ItemOperation ToDomain(
		IReadOnlyList<ItemOperationItemModel> items,
		IReadOnlyList<ItemTransferModel> transfers)
	{
		ArgumentNullException.ThrowIfNull(items);
		ArgumentNullException.ThrowIfNull(transfers);

		return new ItemOperation(
			new ItemOperationId(Id),
			Type,
			SourceType,
			SourceId,
			ActorType,
			ActorId,
			CreatedAt,
			[.. items.Select(static item => item.ToDomain())],
			[.. transfers.Select(static transfer => transfer.ToDomain())]);
	}

	internal static ItemOperationModel FromDomain(ItemOperation operation)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return new ItemOperationModel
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
