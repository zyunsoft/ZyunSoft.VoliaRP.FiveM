using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Models;

/// <summary>
/// Рядок екземпляра предмета у persistence-рівні.
/// </summary>
internal class InventoryItemModel
{
	public required long Id { get; init; }

	public required long DefinitionId { get; init; }

	public required long Quantity { get; init; }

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

}
