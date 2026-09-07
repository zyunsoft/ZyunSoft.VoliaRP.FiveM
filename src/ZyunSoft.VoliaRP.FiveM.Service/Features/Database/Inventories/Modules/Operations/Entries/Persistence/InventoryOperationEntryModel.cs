using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operation.Item.Persistence;

/// <summary>
/// Рядок участі предмета в операції у persistence-рівні.
/// </summary>
internal sealed class ItemOperationItemModel
{
	public required Guid OperationId { get; init; }

	public required long ItemInstanceId { get; init; }

	public required short Direction { get; init; }

	public required int Quantity { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	internal ItemOperationItem ToDomain()
	{
		return new ItemOperationItem(
			new ItemOperationId(OperationId),
			new ItemInstanceId(ItemInstanceId),
			Direction,
			Quantity,
			CreatedAt);
	}

	internal static ItemOperationItemModel FromDomain(ItemOperationItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new ItemOperationItemModel
		{
			OperationId = item.OperationId.Value,
			ItemInstanceId = item.ItemInstanceId.Value,
			Direction = item.Direction,
			Quantity = item.Quantity,
			CreatedAt = item.CreatedAt
		};
	}
}
