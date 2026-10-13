using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.Create;

/// <summary>Створює предмет-рюкзак за кодом зареєстрованого визначення.</summary>
public sealed class ClothingBackpackCreateOperation(
	IClothingBackpackRepository backpackRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Створює рюкзак і розміщує його в інвентарі призначення.</summary>
	public Task<ClothingBackpack> ExecuteAsync(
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
			ClothingBackpackDefinition definition = await backpackRepository.FindDefinitionAsync(code, token)
				?? throw new ClothingBackpackDefinitionNotFoundException();
			ClothingBackpack backpack = new(definition);
			InventoryOperationItemChange change = destinationInventory.PlaceItem(destinationSlot, backpack);
			await backpackRepository.SaveInventoryAsync(destinationInventory, context, [change], token);
			await backpackRepository.SaveAsync(backpack, token);
			return backpack;
		}, cancellationToken);
	}
}
