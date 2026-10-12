using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Garment;

/// <summary>Додає зареєстрований одяг у відповідний слот outfit.</summary>
public sealed class OutfitGarmentAddOperation(
	IOutfitRepository outfitRepository,
	IInventoryItemRepository inventoryItemRepository,
	ClothingItemCreateOperation clothingItemCreateOperation,
	IUnitOfWork unitOfWork)
{
	/// <summary>Створює предмет одягу у вкладеному інвентарі outfit.</summary>
	public Task<ClothingItem> ExecuteAsync(
		InventoryItemId outfitItemId,
		ClothingCatalogKey catalogKey,
		string? variationCode,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemPlacement outfitPlacement = await inventoryItemRepository.FindPlacementAsync(
				outfitItemId,
				transactionCancellationToken)
				?? throw new OutfitNotFoundException();
			if (outfitPlacement.ItemType != OutfitItemType.Value)
			{
				throw new OutfitNotFoundException();
			}

			Outfit outfit = await outfitRepository.FindAsync(
				outfitItemId,
				transactionCancellationToken)
				?? throw new OutfitNotFoundException();
			InventorySlot slot = outfit.GarmentsInventory.GetSlotFor(catalogKey.Type);
			return await clothingItemCreateOperation.ExecuteAsync(
				catalogKey,
				variationCode,
				outfit.GarmentsInventory,
				slot,
				context,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
