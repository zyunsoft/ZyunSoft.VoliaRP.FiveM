using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend.Heritage;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;

/// <summary>
/// Параметри змішування батьківських облич персонажа.
/// </summary>
public sealed record CharacterAppearanceHeadBlend(
	CharacterAppearanceHeritage ShapeFirst,
	CharacterAppearanceHeritage ShapeSecond,
	CharacterAppearanceHeritage ShapeThird,
	CharacterAppearanceHeritage SkinFirst,
	CharacterAppearanceHeritage SkinSecond,
	CharacterAppearanceHeritage SkinThird,
	CharacterAppearanceFactor ShapeMix,
	CharacterAppearanceFactor SkinMix,
	CharacterAppearanceFactor ThirdMix);
