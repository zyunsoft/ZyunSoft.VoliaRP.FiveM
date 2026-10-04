using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;

using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Повна persistence-модель агрегата інвентаря.
/// </summary>
internal sealed class InventoryModel
{
	public required short OwnerType { get; init; }

	public required long OwnerId { get; init; }

	public required short Type { get; init; }

	public required long CurrentWeightGrams { get; init; }

	public required DateTimeOffset CreatedAt { get; init; }

	public required DateTimeOffset UpdatedAt { get; init; }

	public required InventoryTemplateModel Template { get; init; }

	public IReadOnlyList<InventoryContentModel> Contents { get; init; } = [];

	internal InventoryAggregate ToDomain(InventoryFactory inventoryFactory)
	{
		InventoryId id = new(
			new InventoryOwnerType(OwnerType),
			OwnerId,
			new InventoryType(Type));

		InventoryData data = new(
			Template.ToDomain(),
			CurrentWeightGrams,
			[.. Contents.Select(static content => content.ToDomain())],
			CreatedAt,
			UpdatedAt);

		return inventoryFactory.Create(id, data);
	}

	internal static InventoryModel FromDomain(InventoryAggregate inventory)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		return new InventoryModel
		{
			OwnerType = inventory.Id.OwnerType.Value,
			OwnerId = inventory.Id.OwnerId,
			Type = inventory.Id.Type.Value,
			CurrentWeightGrams = inventory.Data.CurrentWeightGrams,
			CreatedAt = inventory.Data.CreatedAt,
			UpdatedAt = inventory.Data.UpdatedAt,
			Template = InventoryTemplateModel.FromDomain(inventory.Data.Template),
			Contents = [.. inventory.Data.Contents.Select(InventoryContentModel.FromDomain)]
		};
	}
}
