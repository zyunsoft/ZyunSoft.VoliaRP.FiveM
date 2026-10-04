using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush;

/// <summary>
/// Розв'язує предмет рум'ян персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBlushResolver(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	CharacterAppearanceItemBlushRepository repository)
	: CharacterAppearanceItemResolver<CharacterAppearanceItemBlush>(
		CharacterAppearanceItemBlush.ItemType,
		inventoryItemRepository,
		itemDefinitionRepository,
		inventoryItemCreateOperation,
		historyRepository,
		repository.GetAsync,
		repository.SaveAsync);
