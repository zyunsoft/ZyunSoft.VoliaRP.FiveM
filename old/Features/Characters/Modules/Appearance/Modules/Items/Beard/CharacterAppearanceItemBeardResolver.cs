using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard;

/// <summary>
/// Розв'язує предмет бороди персонажа.
/// </summary>
public sealed class CharacterAppearanceItemBeardResolver(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	CharacterAppearanceItemBeardRepository repository)
	: CharacterAppearanceItemResolver<CharacterAppearanceItemBeard>(
		CharacterAppearanceItemBeard.ItemType,
		inventoryItemRepository,
		itemDefinitionRepository,
		inventoryItemCreateOperation,
		historyRepository,
		repository.GetAsync,
		repository.SaveAsync);
