using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases.Update;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.UseCases.Apply;

/// <summary>
/// Застосовує typed lipstick-предмет до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemApplyLipstickUseCase(
	CharacterAppearanceItemLipstickRepository appearanceRepository,
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceItemApplyUseCase<CharacterAppearanceItemLipstick>(
		inventoryItemRepository,
		inventoryResolveCommand,
		inventoryUpdateItemUseCase,
		unitOfWork)
{
	protected override InventoryItemType ItemType => CharacterAppearanceItemTypes.Lipstick;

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
