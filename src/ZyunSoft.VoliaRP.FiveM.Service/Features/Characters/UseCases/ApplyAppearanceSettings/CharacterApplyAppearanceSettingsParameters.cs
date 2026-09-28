using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings;

/// <summary>
/// Параметри повної заміни налаштувань зовнішності персонажа.
/// </summary>
public sealed record CharacterApplyAppearanceSettingsParameters(
	ItemInstanceId CharacterId,
	CharacterAppearanceSettings AppearanceSettings);
