using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish;

/// <summary>
/// Стандартний параметр blemish персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinBlemish(
	CharacterAppearanceSettingSkinBlemishStyle Style,
	CharacterAppearanceFactor Opacity);
