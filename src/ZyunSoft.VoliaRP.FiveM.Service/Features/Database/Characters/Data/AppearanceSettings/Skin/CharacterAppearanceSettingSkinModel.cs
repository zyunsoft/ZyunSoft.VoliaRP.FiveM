namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

public sealed record CharacterAppearanceSettingSkinModel(
	CharacterAppearanceSettingSkinLayerModel Ageing,
	CharacterAppearanceSettingSkinLayerModel Blemish,
	CharacterAppearanceSettingSkinLayerModel BodyBlemish,
	CharacterAppearanceSettingSkinLayerModel Complexion,
	CharacterAppearanceSettingSkinLayerModel SunDamage)
{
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
