using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Застосовує typed blush-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyBlushWorkflow(
	CharacterAppearanceItemBlushRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyWorkflow<CharacterAppearanceItemBlush>(
		inventoryItemRepository,
		inventoryResolveCommand,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => InventoryItemType.CharacterBlush;

	protected override CharacterAppearanceItemBlush BindToInventoryItem(
		CharacterAppearanceItemBlush item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemBlush(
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
