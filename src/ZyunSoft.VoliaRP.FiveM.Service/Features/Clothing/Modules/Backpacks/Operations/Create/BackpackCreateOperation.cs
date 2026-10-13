using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.Create;

/// <summary>Створює предмет-рюкзак за кодом зареєстрованого визначення.</summary>
public sealed class BackpackCreateOperation(IBackpackRepository repository, IUnitOfWork unitOfWork)
{
	/// <summary>Створює рюкзак і розміщує його в інвентарі призначення.</summary>
	public Task<Backpack> ExecuteAsync(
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
			BackpackDefinition definition = await repository.FindDefinitionAsync(code, token)
				?? throw new BackpackDefinitionNotFoundException();
			Backpack backpack = new(definition);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, backpack);
			await repository.SaveInventoryAsync(destinationInventory, context, [change], token);
			await repository.SaveAsync(backpack, token);
			return backpack;
		}, cancellationToken);
	}
}
