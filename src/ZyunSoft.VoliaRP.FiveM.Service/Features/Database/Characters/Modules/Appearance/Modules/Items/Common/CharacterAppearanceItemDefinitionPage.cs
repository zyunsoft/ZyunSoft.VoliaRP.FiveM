using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Сторінка визначень предметів зовнішності з курсором наступної сторінки.
/// </summary>
public sealed record CharacterAppearanceItemDefinitionPage<TDefinition>(
	IReadOnlyList<TDefinition> Items,
	InventoryItemDefinitionId? NextCursor);
