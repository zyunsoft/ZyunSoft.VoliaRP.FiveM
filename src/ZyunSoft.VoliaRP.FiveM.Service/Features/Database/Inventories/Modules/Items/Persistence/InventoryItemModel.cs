using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence;

/// <summary>
/// Рядок екземпляра предмета у persistence-рівні.
/// </summary>
internal sealed class InventoryItemModel
{
	public required long Id { get; init; }

	public required long DefinitionId { get; init; }

	public required int Quantity { get; init; }

	public required Guid CreatedByOperationId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryItem ToDomain(InventoryItemDefinition definition)
	{
		ArgumentNullException.ThrowIfNull(definition);

		return new InventoryItem(
			new ItemInstanceId(Id),
			new InventoryItemData(
				definition,
				Quantity,
				new OperationId(CreatedByOperationId),
				CreatedAt,
				UpdatedAt));
	}

	internal static InventoryItemModel FromDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return new InventoryItemModel
		{
			Id = item.Id.Value,
			DefinitionId = item.Data.Definition.Id.Value,
			Quantity = item.Data.Quantity,
			CreatedByOperationId = item.Data.CreatedByOperationId.Value,
			CreatedAt = item.Data.CreatedAt,
			UpdatedAt = item.Data.UpdatedAt
		};
	}
}
