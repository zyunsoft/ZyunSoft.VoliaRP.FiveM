using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings;

/// <summary>
/// Параметри повної заміни налаштувань зовнішності персонажа.
/// </summary>
public sealed record CharacterApplyAppearanceSettingsParameters(
	Character Character,
	CharacterAppearanceSettings AppearanceSettings);
