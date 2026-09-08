using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence;

using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Models;

/// <summary>
/// Повна persistence-модель агрегата інвентаря.
/// </summary>
internal sealed class InventoryModel
{
	public required InventoryDataModel Inventory { get; init; }

	public required InventoryTemplateModel Template { get; init; }

	public IReadOnlyList<InventoryContentModel> Contents { get; init; } = [];

	internal InventoryAggregate ToDomain()
	{
		InventoryId id = new(
			(InventoryOwnerType)Inventory.OwnerType,
			Inventory.OwnerId,
			(InventoryType)Inventory.Type);

		InventoryData data = new(
			Template.ToDomain(),
			Inventory.CurrentWeightGrams,
			[.. Contents.Select(static content => content.ToDomain())],
			Inventory.CreatedAt,
			Inventory.UpdatedAt);

		return new InventoryAggregate(id, data);
	}

	internal static InventoryModel FromDomain(InventoryAggregate inventory)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		return new InventoryModel
		{
			Inventory = InventoryDataModel.FromDomain(inventory.Id, inventory.Data),
			Template = InventoryTemplateModel.FromDomain(inventory.Data.Template),
			Contents = [.. inventory.Data.Contents.Select(InventoryContentModel.FromDomain)]
		};
	}
}
