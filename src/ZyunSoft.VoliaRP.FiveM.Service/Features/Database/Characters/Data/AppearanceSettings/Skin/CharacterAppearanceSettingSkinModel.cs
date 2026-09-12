using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Style;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.SunDamage.Style;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

public sealed record CharacterAppearanceSettingSkinModel(
	CharacterAppearanceSettingSkinLayerModel Ageing,
	CharacterAppearanceSettingSkinLayerModel Blemish,
	CharacterAppearanceSettingSkinLayerModel BodyBlemish,
	CharacterAppearanceSettingSkinLayerModel Complexion,
	CharacterAppearanceSettingSkinLayerModel SunDamage)
{
	internal CharacterAppearanceSettingSkin ToDomain()
	{
		return new CharacterAppearanceSettingSkin(
			new CharacterAppearanceSettingSkinAgeing(
				new CharacterAppearanceSettingSkinAgeingStyle(Ageing.Style),
				new CharacterAppearanceFactor(Ageing.Opacity)),
			new CharacterAppearanceSettingSkinBlemish(
				new CharacterAppearanceSettingSkinBlemishStyle(Blemish.Style),
				new CharacterAppearanceFactor(Blemish.Opacity)),
			new CharacterAppearanceSettingSkinBodyBlemish(
				new CharacterAppearanceSettingSkinBodyBlemishStyle(BodyBlemish.Style),
				new CharacterAppearanceFactor(BodyBlemish.Opacity)),
			new CharacterAppearanceSettingSkinComplexion(
				new CharacterAppearanceSettingSkinComplexionStyle(Complexion.Style),
				new CharacterAppearanceFactor(Complexion.Opacity)),
			new CharacterAppearanceSettingSkinSunDamage(
				new CharacterAppearanceSettingSkinSunDamageStyle(SunDamage.Style),
				new CharacterAppearanceFactor(SunDamage.Opacity)));
	}

	public static CharacterAppearanceSettingSkinModel FromDomain(
		CharacterAppearanceSettingSkin skin)
	{
		return new CharacterAppearanceSettingSkinModel(
			CharacterAppearanceSettingSkinLayerModel.FromDomain(skin.Ageing.Style.Value, skin.Ageing.Opacity.Value),
			CharacterAppearanceSettingSkinLayerModel.FromDomain(skin.Blemish.Style.Value, skin.Blemish.Opacity.Value),
			CharacterAppearanceSettingSkinLayerModel.FromDomain(skin.BodyBlemish.Style.Value, skin.BodyBlemish.Opacity.Value),
			CharacterAppearanceSettingSkinLayerModel.FromDomain(skin.Complexion.Style.Value, skin.Complexion.Opacity.Value),
			CharacterAppearanceSettingSkinLayerModel.FromDomain(skin.SunDamage.Style.Value, skin.SunDamage.Opacity.Value));
	}
}
