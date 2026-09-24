using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings;

/// <summary>
/// Параметри повної заміни налаштувань зовнішності персонажа.
/// </summary>
public sealed record CharacterApplyAppearanceSettingsParameters(
	Character Character,
	CharacterAppearanceSettings AppearanceSettings);
