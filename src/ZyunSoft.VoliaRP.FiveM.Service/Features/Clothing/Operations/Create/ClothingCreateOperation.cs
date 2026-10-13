using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Create;

/// <summary>Створює предмет одягу за його кодом спільного каталогу.</summary>
public sealed class ClothingCreateOperation(
	IClothingRepository clothingRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Створює та розміщує предмет одягу за кодом його визначення.</summary>
	public Task<Clothing> ExecuteAsync(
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
			ClothingDefinition definition = await clothingRepository.FindDefinitionAsync(
				code,
				transactionCancellationToken)
				?? throw new ClothingDefinitionNotFoundException();
			Clothing item = new(definition);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, item);
			await clothingRepository.SaveInventoryAsync(
				destinationInventory,
				context,
				[change],
				transactionCancellationToken);
			await clothingRepository.SaveAsync(item, transactionCancellationToken);
			return item;
		}, cancellationToken);
	}
}
