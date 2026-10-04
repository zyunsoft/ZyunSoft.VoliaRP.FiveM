using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.UseCases.Change;

/// <summary>
/// Параметри зміни пластики й інших незмінно налаштовуваних рис.
/// </summary>
public sealed record CharacterAppearanceCustomizationChangeParameters(
	InventoryItemId CharacterId,
	CharacterAppearanceSettings Settings);
