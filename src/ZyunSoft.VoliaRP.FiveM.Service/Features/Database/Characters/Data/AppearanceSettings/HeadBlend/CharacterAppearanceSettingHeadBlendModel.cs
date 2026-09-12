using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Heritage;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend;

public sealed record CharacterAppearanceSettingHeadBlendModel(
	short ShapeFirst,
	short ShapeSecond,
	short ShapeThird,
	short SkinFirst,
	short SkinSecond,
	short SkinThird,
	double ShapeMix,
	double SkinMix,
	double ThirdMix)
{
	internal CharacterAppearanceSettingHeadBlend ToDomain()
	{
		return new CharacterAppearanceSettingHeadBlend(
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeFirst),
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeSecond),
			new CharacterAppearanceSettingHeadBlendHeritage(ShapeThird),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinFirst),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinSecond),
			new CharacterAppearanceSettingHeadBlendHeritage(SkinThird),
			new CharacterAppearanceFactor(ShapeMix),
			new CharacterAppearanceFactor(SkinMix),
			new CharacterAppearanceFactor(ThirdMix));
	}

	public static CharacterAppearanceSettingHeadBlendModel FromDomain(
		CharacterAppearanceSettingHeadBlend headBlend)
	{
		return new CharacterAppearanceSettingHeadBlendModel(
			headBlend.ShapeFirst.Index,
			headBlend.ShapeSecond.Index,
			headBlend.ShapeThird.Index,
			headBlend.SkinFirst.Index,
			headBlend.SkinSecond.Index,
			headBlend.SkinThird.Index,
			headBlend.ShapeMix.Value,
			headBlend.SkinMix.Value,
			headBlend.ThirdMix.Value);
	}
}
