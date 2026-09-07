using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Persistence;

/// <summary>
/// Рядок екземпляра предмета у persistence-рівні.
/// </summary>
internal sealed class InventoryItemInstanceModel
{
	public required long Id { get; init; }

	public required long InventoryItemDefinitionId { get; init; }

	public required int Quantity { get; init; }

	public required short Status { get; init; }

	public required Guid CreatedByInventoryOperationId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal InventoryItemInstance ToDomain()
	{
		return new InventoryItemInstance(
			new InventoryItemInstanceId(Id),
			new InventoryItemDefinitionId(InventoryItemDefinitionId),
			Quantity,
			Status,
			new InventoryOperationId(CreatedByInventoryOperationId),
			CreatedAt,
			UpdatedAt);
	}

	internal static InventoryItemInstanceModel FromDomain(InventoryItemInstance instance)
	{
		ArgumentNullException.ThrowIfNull(instance);

		return new InventoryItemInstanceModel
		{
			Id = instance.Id
				?.Value
				?? throw new InvalidOperationException("Persistence-модель екземпляра предмета потребує ідентифікатор."),
			InventoryItemDefinitionId = instance.InventoryItemDefinitionId.Value,
			Quantity = instance.Quantity,
			Status = instance.Status,
			CreatedByInventoryOperationId = instance.CreatedByInventoryOperationId.Value,
			CreatedAt = instance.CreatedAt,
			UpdatedAt = instance.UpdatedAt
		};
	}
}
