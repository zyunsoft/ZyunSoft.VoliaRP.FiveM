using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Operations.Create;

/// <summary>Створює предмет лінзи за кодом її каталогу.</summary>
public sealed class LensCreateOperation(
	ILensRepository lensRepository,
	IUnitOfWork unitOfWork,
	TimeProvider timeProvider)
{
	/// <summary>Створює лінзу та розміщує її у вибраному слоті інвентаря.</summary>
	public Task<Lens> ExecuteAsync(
		Inventory destinationInventory,
		int destinationSlot,
		CatalogCode code,
		DateTimeOffset expiresAt,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		ArgumentNullException.ThrowIfNull(code);
		if (expiresAt <= timeProvider.GetUtcNow())
		{
			throw new LensExpirationInvalidException();
		}
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			LensDefinition definition = await lensRepository.FindDefinitionAsync(code, transactionCancellationToken)
				?? throw new LensDefinitionNotFoundException();
			Lens lens = new(definition, expiresAt);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, lens);
			await lensRepository.SaveInventoryAsync(
				destinationInventory,
				context,
				[change],
				transactionCancellationToken);
			await lensRepository.SaveAsync(lens, transactionCancellationToken);
			return lens;
		}, cancellationToken);
	}
}
