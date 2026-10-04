using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow;

/// <summary>
/// Розв'язує предмет брів персонажа.
/// </summary>
public sealed class CharacterAppearanceItemEyebrowResolver(
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	CharacterAppearanceItemEyebrowRepository repository)
	: CharacterAppearanceItemResolver<CharacterAppearanceItemEyebrow>(
		CharacterAppearanceItemEyebrow.ItemType,
		inventoryItemRepository,
		itemDefinitionRepository,
		inventoryItemCreateOperation,
		historyRepository,
		repository.GetAsync,
		repository.SaveAsync);
