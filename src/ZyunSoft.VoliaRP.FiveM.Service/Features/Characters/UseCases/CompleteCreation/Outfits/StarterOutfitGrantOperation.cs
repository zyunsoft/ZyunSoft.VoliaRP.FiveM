using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

using ClothingItem = ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Clothing;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Outfits;

/// <summary>Видає реальні предмети стартового образу в поточній транзакції завершення створення.</summary>
public sealed class StarterOutfitGrantOperation(IClothingRepository clothingRepository, IClothingOutfitRepository outfitRepository)
{
	public async Task ExecuteAsync(Character character, Guid userId, string? code, CancellationToken cancellationToken)
	{
		StarterOutfitCatalog.Outfit preset = StarterOutfitCatalog.Find(code, character.Gender);
		ClothingOutfit outfit = character.GetOutfit();
		if (outfit.GetItems().Count != 0)
		{
			throw new InvalidOperationException("Стартовий одяг можна видати лише в порожній аутфіт.");
		}

		List<ClothingItem> items = [];
		foreach (var itemCode in preset.Items.Values)
		{
			StarterOutfitCatalog.Item catalogItem = StarterOutfitCatalog.FindItem(itemCode);
			ClothingDefinition definition = await clothingRepository.FindDefinitionAsync(new CatalogCode(itemCode), cancellationToken)
				?? throw new ClothingDefinitionNotFoundException();
			if ((int)definition.Type != catalogItem.Type)
			{
				throw new InvalidOperationException("Тип стартового одягу не відповідає каталогу.");
			}
			items.Add(new ClothingItem(definition));
		}
		InventoryOperationItemChange[] changes = [.. items.Select(character.PlaceClothingInOutfit)];
		outfit.Rename(new ClothingOutfitName(preset.Label));
		InventoryOperationContext context = new(InventoryOperationTypeCodes.ItemCreation,
			new(InventoryOwnerTypeCodes.User, userId), new(InventoryOwnerTypeCodes.User, userId));
		await outfitRepository.SaveInventoryAsync(outfit, context, changes, cancellationToken);
		foreach (ClothingItem item in items)
		{
			await clothingRepository.SaveAsync(item, cancellationToken);
		}

		await outfitRepository.SaveAsync(outfit, cancellationToken);
	}
}
