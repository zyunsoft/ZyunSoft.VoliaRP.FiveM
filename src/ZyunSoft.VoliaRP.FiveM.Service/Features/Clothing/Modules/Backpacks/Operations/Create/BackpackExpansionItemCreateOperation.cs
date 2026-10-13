using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.Create;

/// <summary>Створює звичайний предмет розширення за кодом каталогу.</summary>
public sealed class BackpackExpansionItemCreateOperation(
	IBackpackExpansionItemRepository repository,
	IBackpackRepository backpackRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Створює предмет і розміщує його у вибраному інвентарі.</summary>
	public Task<BackpackExpansionItem> ExecuteAsync(
		Inventory destinationInventory,
		int destinationSlot,
		CatalogCode code,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destinationInventory);
		ArgumentNullException.ThrowIfNull(code);
		return unitOfWork.ExecuteAsync(async token =>
		{
			BackpackExpansionItemDefinition definition = await repository.FindDefinitionAsync(code, token)
				?? throw new BackpackExpansionDefinitionNotFoundException();
			BackpackExpansionItem item = new(definition);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, item);
			await backpackRepository.SaveInventoryAsync(destinationInventory, context, [change], token);
			await repository.SaveAsync(item, token);
			return item;
		}, cancellationToken);
	}
}
