using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Persistence.Models;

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
