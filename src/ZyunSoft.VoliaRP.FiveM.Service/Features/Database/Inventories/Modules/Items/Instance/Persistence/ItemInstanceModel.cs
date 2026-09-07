using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Instance.Persistence;

/// <summary>
/// Рядок екземпляра предмета у persistence-рівні.
/// </summary>
internal sealed class ItemInstanceModel
{
	public required long Id { get; init; }

	public required long DefinitionId { get; init; }

	public required int Quantity { get; init; }

	public required short Status { get; init; }

	public required Guid CreatedByOperationId { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	internal ItemInstance ToDomain()
	{
		return new ItemInstance(
			new ItemInstanceId(Id),
			new ItemDefinitionId(DefinitionId),
			Quantity,
			Status,
			new ItemOperationId(CreatedByOperationId),
			CreatedAt,
			UpdatedAt);
	}

	internal static ItemInstanceModel FromDomain(ItemInstance instance)
	{
		ArgumentNullException.ThrowIfNull(instance);

		return new ItemInstanceModel
		{
			Id = instance.Id
				?.Value
				?? throw new InvalidOperationException("Persistence-модель екземпляра предмета потребує ідентифікатор."),
			DefinitionId = instance.DefinitionId.Value,
			Quantity = instance.Quantity,
			Status = instance.Status,
			CreatedByOperationId = instance.CreatedByOperationId.Value,
			CreatedAt = instance.CreatedAt,
			UpdatedAt = instance.UpdatedAt
		};
	}
}
