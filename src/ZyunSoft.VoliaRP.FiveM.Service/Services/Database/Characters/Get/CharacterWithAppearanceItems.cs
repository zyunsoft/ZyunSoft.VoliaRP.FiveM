using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get;

/// <summary>
/// Персонаж із повністю завантаженими предметами зовнішності.
/// </summary>
public sealed record CharacterWithAppearanceItems(
	Character Character,
	CharacterAppearanceItems AppearanceItems);
