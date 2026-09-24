using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup.UseCases.Apply;

/// <summary>
/// Застосовує typed makeup-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyMakeupUseCase(
	CharacterAppearanceItemMakeupRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemMakeup>(
		inventoryItemRepository,
		appearanceInventoryResolver,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemTypes.Makeup;

	protected override CharacterAppearanceItemMakeup BindToInventoryItem(
		CharacterAppearanceItemMakeup item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemMakeup(
			item.Definition with { ItemDefinitionId = inventoryItem.Data.Definition.Id },
			item.Instance with { ItemInstanceId = inventoryItem.Id });
	}

	protected override Task<CharacterAppearanceItemMakeup> SaveTypedItemAsync(
		CharacterAppearanceItemMakeup item,
		CancellationToken cancellationToken)
	{
		return appearanceRepository.SaveAsync(item, cancellationToken);
	}
}
