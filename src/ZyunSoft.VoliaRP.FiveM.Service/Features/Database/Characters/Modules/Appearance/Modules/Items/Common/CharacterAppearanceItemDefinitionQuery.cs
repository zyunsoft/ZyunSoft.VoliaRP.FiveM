using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Курсорний запит каталогу визначень предметів зовнішності.
/// </summary>
public sealed record CharacterAppearanceItemDefinitionQuery(
	int Limit,
	InventoryItemDefinitionId? Cursor = null,
	CharacterAppearanceItemCollectionCode? CollectionCode = null);
