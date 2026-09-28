using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair;

/// <summary>
/// Розв'язує предмет волосся персонажа.
/// </summary>
public sealed class CharacterAppearanceItemHairResolver(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	CharacterAppearanceItemHairRepository repository)
	: CharacterAppearanceItemResolver<CharacterAppearanceItemHair>(
		CharacterAppearanceItemHair.ItemType,
		inventoryItemRepository,
		itemDefinitionRepository,
		inventoryItemCreateOperation,
		historyRepository,
		repository.GetAsync,
		repository.SaveAsync);
