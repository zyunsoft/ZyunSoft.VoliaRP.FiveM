using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.UseCases.Apply;

/// <summary>
/// Застосовує typed eyebrow-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyEyebrowUseCase(
	CharacterAppearanceItemEyebrowRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateOperation inventoryUpdateItemUseCase,
	CharacterAppearanceItemHistoryRepository appearanceItemHistoryRepository,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemEyebrow>(
		inventoryItemRepository,
		appearanceInventoryResolver,
		inventoryUpdateItemUseCase,
		appearanceItemHistoryRepository,
		appearanceRepository.GetAsync,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemEyebrow.ItemType;

	protected override CharacterAppearanceItemEyebrow BindToInventoryItem(
		CharacterAppearanceItemEyebrow item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemEyebrow(
			inventoryItem,
			item.Definition with { ItemDefinitionId = inventoryItem.Data.Definition.Id },
			item.Instance with { ItemInstanceId = inventoryItem.Id });
	}

	protected override Task<CharacterAppearanceItemEyebrow> SaveTypedItemAsync(
		CharacterAppearanceItemEyebrow item,
		CancellationToken cancellationToken)
	{
		return appearanceRepository.SaveAsync(item, cancellationToken);
	}
}
