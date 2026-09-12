using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;

using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;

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

	internal InventoryAggregate ToDomain()
	{
		InventoryId id = new(
			(InventoryOwnerType)OwnerType,
			OwnerId,
			(InventoryType)Type);

		InventoryData data = new(
			Template.ToDomain(),
			CurrentWeightGrams,
			[.. Contents.Select(static content => content.ToDomain())],
			CreatedAt,
			UpdatedAt);

		return new InventoryAggregate(id, data);
	}

	internal static InventoryModel FromDomain(InventoryAggregate inventory)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		return new InventoryModel
		{
			OwnerType = (short)inventory.Id.OwnerType,
			OwnerId = inventory.Id.OwnerId,
			Type = (short)inventory.Id.Type,
			CurrentWeightGrams = inventory.Data.CurrentWeightGrams,
			CreatedAt = inventory.Data.CreatedAt,
			UpdatedAt = inventory.Data.UpdatedAt,
			Template = InventoryTemplateModel.FromDomain(inventory.Data.Template),
			Contents = [.. inventory.Data.Contents.Select(InventoryContentModel.FromDomain)]
		};
	}
}
