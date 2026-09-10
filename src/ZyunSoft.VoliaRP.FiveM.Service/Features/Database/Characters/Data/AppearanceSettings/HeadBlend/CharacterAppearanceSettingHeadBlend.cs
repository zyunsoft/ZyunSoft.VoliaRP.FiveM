using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;

/// <summary>
/// Параметри змішування батьківських облич персонажа.
/// </summary>
public sealed record CharacterAppearanceSettingHeadBlend(
	CharacterAppearanceSettingHeadBlendHeritage ShapeFirst,
	CharacterAppearanceSettingHeadBlendHeritage ShapeSecond,
	CharacterAppearanceSettingHeadBlendHeritage ShapeThird,
	CharacterAppearanceSettingHeadBlendHeritage SkinFirst,
	CharacterAppearanceSettingHeadBlendHeritage SkinSecond,
	CharacterAppearanceSettingHeadBlendHeritage SkinThird,
	CharacterAppearanceFactor ShapeMix,
	CharacterAppearanceFactor SkinMix,
	CharacterAppearanceFactor ThirdMix);
