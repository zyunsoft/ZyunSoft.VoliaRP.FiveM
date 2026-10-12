using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Operations.Create;

/// <summary>Створює предмет одягу за його кодом спільного каталогу.</summary>
public sealed class ClothingItemCreateOperation(
	IClothingItemRepository clothingItemRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Створює та розміщує предмет одягу за кодом його визначення.</summary>
	public Task<ClothingItem> ExecuteAsync(
		Inventory destinationInventory,
		int destinationSlot,
		CatalogCode code,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		ArgumentNullException.ThrowIfNull(code);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			ClothingItemDefinition definition = await clothingItemRepository.FindDefinitionAsync(
				code,
				transactionCancellationToken)
				?? throw new ClothingItemDefinitionNotFoundException();
			ClothingItem item = new(definition);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, item);
			await clothingItemRepository.SaveInventoryAsync(
				destinationInventory,
				context,
				[change],
				transactionCancellationToken);
			await clothingItemRepository.SaveAsync(item, transactionCancellationToken);
			return item;
		}, cancellationToken);
	}
}
