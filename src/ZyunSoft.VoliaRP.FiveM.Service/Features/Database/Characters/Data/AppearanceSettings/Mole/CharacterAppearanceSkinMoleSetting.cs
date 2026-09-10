using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole;

/// <summary>
/// Стандартний параметр mole персонажа.
/// </summary>
public sealed record CharacterAppearanceSkinMoleSetting(
	CharacterAppearanceSkinMoleStyle Style,
	CharacterAppearanceFactor Opacity);
