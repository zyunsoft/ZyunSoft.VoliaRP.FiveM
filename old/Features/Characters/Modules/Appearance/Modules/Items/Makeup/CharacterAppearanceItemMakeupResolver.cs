using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup;

/// <summary>
/// Розв'язує предмет макіяжу персонажа.
/// </summary>
public sealed class CharacterAppearanceItemMakeupResolver(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	CharacterAppearanceItemMakeupRepository repository)
	: CharacterAppearanceItemResolver<CharacterAppearanceItemMakeup>(
		CharacterAppearanceItemMakeup.ItemType,
		inventoryItemRepository,
		itemDefinitionRepository,
		inventoryItemCreateOperation,
		historyRepository,
		repository.GetAsync,
		repository.SaveAsync);
