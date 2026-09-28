using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard.UseCases.Apply;

/// <summary>
/// Застосовує typed beard-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyBeardUseCase(
	CharacterAppearanceItemBeardRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateOperation inventoryUpdateItemUseCase,
	CharacterAppearanceItemHistoryRepository appearanceItemHistoryRepository,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemBeard>(
		inventoryItemRepository,
		appearanceInventoryResolver,
		inventoryUpdateItemUseCase,
		appearanceItemHistoryRepository,
		appearanceRepository.GetAsync,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemBeard.ItemType;

	protected override CharacterAppearanceItemBeard BindToInventoryItem(
		CharacterAppearanceItemBeard item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemBeard(
			inventoryItem,
			item.Definition with { ItemDefinitionId = inventoryItem.Data.Definition.Id },
			item.Instance with { ItemInstanceId = inventoryItem.Id });
	}

	protected override Task<CharacterAppearanceItemBeard> SaveTypedItemAsync(
		CharacterAppearanceItemBeard item,
		CancellationToken cancellationToken)
	{
		return appearanceRepository.SaveAsync(item, cancellationToken);
	}
}
