using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Operations.Create;

/// <summary>Створює аутфіт у вибраному інвентарі.</summary>
public sealed class ClothingOutfitCreateOperation(IClothingOutfitRepository outfitRepository, IUnitOfWork unitOfWork)
{
	/// <summary>Створює аутфіт і атомарно зберігає його розміщення та назву.</summary>
	public Task<ClothingOutfit> ExecuteAsync(
		Inventory destinationInventory,
		int destinationSlot,
		ClothingOutfitName name,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		ArgumentNullException.ThrowIfNull(name);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			ClothingOutfit outfit = new(name);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, outfit);
			await outfitRepository.SaveInventoryAsync(
				destinationInventory,
				context,
				[change],
				transactionCancellationToken);
			await outfitRepository.SaveAsync(outfit, transactionCancellationToken);
			return outfit;
		}, cancellationToken);
	}
}
