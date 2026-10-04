using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick.UseCases.Apply;

/// <summary>
/// Застосовує typed lipstick-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyLipstickUseCase(
	CharacterAppearanceItemLipstickRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateOperation inventoryUpdateItemUseCase,
	CharacterAppearanceItemHistoryRepository appearanceItemHistoryRepository,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemLipstick>(
		inventoryItemRepository,
		appearanceInventoryResolver,
		inventoryUpdateItemUseCase,
		appearanceItemHistoryRepository,
		appearanceRepository.GetAsync,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemLipstick.ItemType;

	protected override CharacterAppearanceItemLipstick BindToInventoryItem(
		CharacterAppearanceItemLipstick item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemLipstick(
			inventoryItem,
			item.Definition with { ItemDefinitionId = inventoryItem.Data.Definition.Id },
			item.Instance with { ItemInstanceId = inventoryItem.Id });
	}

	protected override Task<CharacterAppearanceItemLipstick> SaveTypedItemAsync(
		CharacterAppearanceItemLipstick item,
		CancellationToken cancellationToken)
	{
		return appearanceRepository.SaveAsync(item, cancellationToken);
	}
}
