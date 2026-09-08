using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence;

/// <summary>
/// Рядок екземпляра предмета у persistence-рівні.
/// </summary>
internal sealed class InventoryItemModel
{
	public required long Id { get; init; }

	public required long InventoryItemDefinitionId { get; init; }

	public required int Quantity { get; init; }

	public required Guid CreatedByInventoryOperationId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryItem ToDomain()
	{
		return new InventoryItem(
			new InventoryItemInstanceId(Id),
			new InventoryItemData(
				new InventoryItemDefinitionId(InventoryItemDefinitionId),
				Quantity,
				new InventoryOperationId(CreatedByInventoryOperationId),
				CreatedAt,
				UpdatedAt));
	}

	internal static InventoryItemModel FromDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryItemModel
		{
			Id = item.Id.Value,
			InventoryItemDefinitionId = item.Data.InventoryItemDefinitionId.Value,
			Quantity = item.Data.Quantity,
			CreatedByInventoryOperationId = item.Data.CreatedByInventoryOperationId.Value,
			CreatedAt = item.Data.CreatedAt,
			UpdatedAt = item.Data.UpdatedAt
		};
	}
}
