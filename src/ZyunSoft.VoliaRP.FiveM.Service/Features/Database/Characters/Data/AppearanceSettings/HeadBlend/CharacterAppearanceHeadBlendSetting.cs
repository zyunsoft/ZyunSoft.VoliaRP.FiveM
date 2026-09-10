using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;

/// <summary>
/// Параметри змішування батьківських облич персонажа.
/// </summary>
public sealed record CharacterAppearanceHeadBlendSetting(
	CharacterAppearanceHeadBlendHeritage ShapeFirst,
	CharacterAppearanceHeadBlendHeritage ShapeSecond,
	CharacterAppearanceHeadBlendHeritage ShapeThird,
	CharacterAppearanceHeadBlendHeritage SkinFirst,
	CharacterAppearanceHeadBlendHeritage SkinSecond,
	CharacterAppearanceHeadBlendHeritage SkinThird,
	CharacterAppearanceFactor ShapeMix,
	CharacterAppearanceFactor SkinMix,
	CharacterAppearanceFactor ThirdMix);
