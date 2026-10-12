using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Operations.Outfits;

/// <summary>Створює аутфіт у вибраному інвентарі.</summary>
public sealed class OutfitCreateOperation(IOutfitRepository outfitRepository, IUnitOfWork unitOfWork)
{
	/// <summary>Створює аутфіт і атомарно зберігає його розміщення та назву.</summary>
	public Task<Outfit> ExecuteAsync(
		Inventory destinationInventory,
		int destinationSlot,
		OutfitName name,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		ArgumentNullException.ThrowIfNull(name);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Outfit outfit = new(name);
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
