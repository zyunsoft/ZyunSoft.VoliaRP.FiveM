using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Repositories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Create;

/// <summary>
/// Створює окремий предмет одягу у вказаному інвентарі.
/// </summary>
public sealed class ClothingItemCreateOperation(
	IClothingCatalogRepository clothingCatalogRepository,
	IClothingItemRepository clothingItemRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Створює предмет за каталогом і розміщує його у вибраному інвентарі.
	/// </summary>
	public Task<ClothingItem> ExecuteAsync(
		ClothingCatalogKey catalogKey,
		string? variationCode,
		Inventory destination,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			ClothingCatalogOption catalogOption = await clothingCatalogRepository.FindByCodeAsync(
				catalogKey.Type,
				catalogKey.CollectionCode,
				catalogKey.Code,
				transactionCancellationToken)
				?? throw new ClothingCatalogOptionNotFoundException();

			if (variationCode is not null
				&& catalogOption.Definition.FindVariation(variationCode) is null)
			{
				throw new ClothingCatalogVariationNotFoundException();
			}

			InventoryItemId itemId = await inventoryItemCreateOperation.ExecuteAsync(
				catalogKey.Type.ItemType,
				catalogOption.Definition.Weight,
				destination,
				slot,
				context,
				transactionCancellationToken);
			ClothingItem item = new(itemId, catalogOption, variationCode);
			await clothingItemRepository.SaveAsync(item, transactionCancellationToken);
			return item;
		}, cancellationToken);
	}
}
