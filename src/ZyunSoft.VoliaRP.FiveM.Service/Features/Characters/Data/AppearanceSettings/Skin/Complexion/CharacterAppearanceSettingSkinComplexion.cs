using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Complexion.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Complexion;

/// <summary>
/// Стандартний параметр complexion персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinComplexion(
	CharacterAppearanceSettingSkinComplexionStyle Style,
	CharacterAppearanceFactor Opacity);
