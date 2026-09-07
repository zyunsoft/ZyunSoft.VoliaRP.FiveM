using ZyunSoft.VoliaRP.FiveM.Service.Common.Enums.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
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
	public required InventoryRecordModel Inventory { get; init; }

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

		return InventoryAggregate.FromData(id, data);
	}

	internal static InventoryModel FromDomain(InventoryAggregate inventory)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		return new InventoryModel
		{
			Inventory = InventoryRecordModel.FromDomain(inventory.Id, inventory.Data),
			Template = InventoryTemplateModel.FromDomain(inventory.Data.Template),
			Contents = [.. inventory.Data.Contents.Select(InventoryContentModel.FromDomain)]
		};
	}
}
