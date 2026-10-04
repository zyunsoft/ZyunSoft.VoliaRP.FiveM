using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Mole;

/// <summary>
/// Стандартний параметр mole персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinMole(
	CharacterAppearanceSettingSkinMoleStyle Style,
	CharacterAppearanceFactor Opacity);
