using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Розширені дані персонажа з додатковими модулями.
/// </summary>
public sealed record CharacterDetails(
	Character Character,
	CharacterAppearanceItems AppearanceItems);
