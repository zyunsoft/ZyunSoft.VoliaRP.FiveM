using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Застосовує typed beard-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyBeardWorkflow(
	CharacterAppearanceItemBeardRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemCreateUseCase inventoryCreateItemUseCase,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyWorkflow<CharacterAppearanceItemBeard>(
		inventoryItemRepository,
		inventoryResolveCommand,
		inventoryCreateItemUseCase,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => InventoryItemType.CharacterBeard;

	protected override string DefinitionCode => InventoryItemCodes.CharacterAppearanceItemBeard;

	protected override CharacterAppearanceItemBeard BindToInventoryItem(
		CharacterAppearanceItemBeard item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemBeard(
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
