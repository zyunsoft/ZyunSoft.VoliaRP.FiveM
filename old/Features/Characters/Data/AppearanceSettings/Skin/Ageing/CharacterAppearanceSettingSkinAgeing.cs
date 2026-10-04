using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Ageing.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.AppearanceSettings.Skin.Ageing;

/// <summary>
/// Стандартний параметр ageing персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinAgeing(
	CharacterAppearanceSettingSkinAgeingStyle Style,
	CharacterAppearanceFactor Opacity);
