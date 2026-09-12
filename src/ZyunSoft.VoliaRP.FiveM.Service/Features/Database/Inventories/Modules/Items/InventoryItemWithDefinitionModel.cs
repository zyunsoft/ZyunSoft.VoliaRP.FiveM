using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Рядок екземпляра предмета разом із його визначенням у persistence-рівні.
/// </summary>
internal sealed class InventoryItemWithDefinitionModel : InventoryItemModel
{
	public required string DefinitionCode { get; init; }

	public required short DefinitionType { get; init; }

	public required long DefinitionUnitWeightGrams { get; init; }

	public required bool DefinitionIsStackable { get; init; }

	public required int DefinitionMaxStackQuantity { get; init; }

	public required DateTimeOffset DefinitionCreatedAt { get; init; }

	public required DateTimeOffset DefinitionUpdatedAt { get; init; }

	internal static new InventoryItemWithDefinitionModel FromDomain(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		InventoryItemModel itemModel = InventoryItemModel.FromDomain(item);
		InventoryItemDefinition definition = item.Data.Definition;
		return new InventoryItemWithDefinitionModel
		{
			Id = itemModel.Id,
			DefinitionId = itemModel.DefinitionId,
			Quantity = itemModel.Quantity,
			CreatedByOperationId = itemModel.CreatedByOperationId,
			CreatedAt = itemModel.CreatedAt,
			UpdatedAt = itemModel.UpdatedAt,
			DefinitionCode = definition.Code,
			DefinitionType = (short)definition.Type,
			DefinitionUnitWeightGrams = definition.UnitWeightGrams,
			DefinitionIsStackable = definition.IsStackable,
			DefinitionMaxStackQuantity = definition.MaxStackQuantity,
			DefinitionCreatedAt = definition.CreatedAt,
			DefinitionUpdatedAt = definition.UpdatedAt
		};
	}

	internal InventoryItem ToDomain()
	{
		InventoryItemDefinition definition = new(
			new InventoryItemDefinitionId(DefinitionId),
			DefinitionCode,
			(InventoryItemType)DefinitionType,
			DefinitionUnitWeightGrams,
			DefinitionIsStackable,
			DefinitionMaxStackQuantity,
			DefinitionCreatedAt,
			DefinitionUpdatedAt);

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
