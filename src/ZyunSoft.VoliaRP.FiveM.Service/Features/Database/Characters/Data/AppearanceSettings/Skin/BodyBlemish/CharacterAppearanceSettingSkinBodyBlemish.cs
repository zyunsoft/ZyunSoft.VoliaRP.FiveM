using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;

/// <summary>
/// Стандартний параметр body blemish персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingSkinBodyBlemish(
	CharacterAppearanceSettingSkinBodyBlemishStyle Style,
	CharacterAppearanceFactor Opacity);
