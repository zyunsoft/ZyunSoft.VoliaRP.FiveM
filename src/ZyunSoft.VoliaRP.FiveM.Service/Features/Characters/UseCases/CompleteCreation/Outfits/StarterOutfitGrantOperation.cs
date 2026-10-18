using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
using ClothingItem = ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Clothing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Outfits;

/// <summary>Видає реальні предмети стартового образу в поточній транзакції завершення створення.</summary>
public sealed class StarterOutfitGrantOperation(IClothingRepository clothingRepository, IClothingOutfitRepository outfitRepository)
{
	public async Task ExecuteAsync(Character character, Guid userId, string? code, CancellationToken cancellationToken)
	{
		var preset = StarterOutfitCatalog.Find(code, character.Gender);
		ClothingOutfit outfit = character.GetOutfit();
		if (outfit.GetItems().Count != 0)
			throw new InvalidOperationException("Стартовий одяг можна видати лише в порожній аутфіт.");
		List<ClothingItem> items = [];
		foreach (string itemCode in preset.Items.Values)
		{
			var catalogItem = StarterOutfitCatalog.FindItem(itemCode);
			var definition = await clothingRepository.FindDefinitionAsync(new CatalogCode(itemCode), cancellationToken)
				?? throw new ClothingDefinitionNotFoundException();
			if ((int)definition.Type != catalogItem.Type)
				throw new InvalidOperationException("Тип стартового одягу не відповідає каталогу.");
			items.Add(new ClothingItem(definition));
		}
		var changes = items.Select(item => outfit.PlaceItem(item)).ToArray();
		outfit.Rename(new ClothingOutfitName(preset.Label));
		InventoryOperationContext context = new(InventoryOperationTypeCodes.ItemCreation,
			new(InventoryOwnerTypeCodes.User, userId), new(InventoryOwnerTypeCodes.User, userId));
		await outfitRepository.SaveInventoryAsync(outfit, context, changes, cancellationToken);
		foreach (var item in items) await clothingRepository.SaveAsync(item, cancellationToken);
		await outfitRepository.SaveAsync(outfit, cancellationToken);
	}
}
