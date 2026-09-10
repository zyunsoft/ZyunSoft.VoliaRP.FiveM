using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Застосовує typed lipstick-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyLipstickWorkflow(
	CharacterAppearanceItemLipstickRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemCreateUseCase inventoryCreateItemUseCase,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyWorkflow<CharacterAppearanceItemLipstick>(
		inventoryItemRepository,
		inventoryResolveCommand,
		inventoryCreateItemUseCase,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => InventoryItemType.CharacterLipstick;

	protected override string DefinitionCode => InventoryItemCodes.CharacterAppearanceItemLipstick;

	protected override CharacterAppearanceItemLipstick BindToInventoryItem(
		CharacterAppearanceItemLipstick item,
		InventoryItem inventoryItem)
	{
		return new CharacterAppearanceItemLipstick(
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
