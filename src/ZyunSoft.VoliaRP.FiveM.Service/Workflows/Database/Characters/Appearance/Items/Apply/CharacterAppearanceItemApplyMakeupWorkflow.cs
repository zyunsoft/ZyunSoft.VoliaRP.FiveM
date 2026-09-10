using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Застосовує typed makeup-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyMakeupWorkflow(
	CharacterAppearanceItemMakeupRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyWorkflow<CharacterAppearanceItemMakeup>(
		inventoryItemRepository,
		inventoryResolveCommand,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => InventoryItemType.CharacterMakeup;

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
