using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create;

/// <summary>
/// Створює outfit-предмет у кишенях персонажа разом із його вкладеним інвентарем.
/// </summary>
public sealed class OutfitCreateOperation(
	InventoryItemCreateOperation inventoryItemCreateOperation,
	InventoryCreateOperation inventoryCreateOperation,
	IOutfitRepository outfitRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Створює переносимий outfit і порожній інвентар його предметів.
	/// </summary>
	public Task<Outfit> ExecuteAsync(
		Inventory destinationInventory,
		InventorySlot? destinationSlot,
		OutfitName name,
		InventoryWeight ownWeight,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemId itemId = await inventoryItemCreateOperation.ExecuteAsync(
				OutfitItemType.Value,
				ownWeight,
				destinationInventory,
				destinationSlot,
				context,
				transactionCancellationToken);
			Outfit outfit = new(itemId, name);
			await outfitRepository.SaveAsync(outfit, transactionCancellationToken);
			await inventoryCreateOperation.ExecuteAsync(
				outfit.GarmentsInventory,
				context,
				transactionCancellationToken);
			return outfit;
		}, cancellationToken);
	}
}
