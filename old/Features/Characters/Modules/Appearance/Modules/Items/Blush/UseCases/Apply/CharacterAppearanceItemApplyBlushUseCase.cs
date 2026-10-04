using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush.UseCases.Apply;

/// <summary>
/// Застосовує typed blush-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyBlushUseCase(
	CharacterAppearanceItemBlushRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateOperation inventoryUpdateItemUseCase,
	CharacterAppearanceItemHistoryRepository appearanceItemHistoryRepository,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemBlush>(
		inventoryItemRepository,
		appearanceInventoryResolver,
		inventoryUpdateItemUseCase,
		appearanceItemHistoryRepository,
		appearanceRepository.GetAsync,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemBlush.ItemType;

	protected override CharacterAppearanceItemBlush BindToInventoryItem(
		CharacterAppearanceItemBlush item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemBlush(
			inventoryItem,
			item.Definition with { ItemDefinitionId = inventoryItem.Data.Definition.Id },
			item.Instance with { ItemInstanceId = inventoryItem.Id });
	}

	protected override Task<CharacterAppearanceItemBlush> SaveTypedItemAsync(
		CharacterAppearanceItemBlush item,
		CancellationToken cancellationToken)
	{
		return appearanceRepository.SaveAsync(item, cancellationToken);
	}
}
