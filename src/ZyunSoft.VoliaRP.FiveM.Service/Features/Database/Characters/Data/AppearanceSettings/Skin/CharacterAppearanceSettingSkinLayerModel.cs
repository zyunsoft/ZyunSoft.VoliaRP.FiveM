using System.Globalization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin;

public sealed record CharacterAppearanceSettingSkinLayerModel(
	int Style,
	double Opacity)
{
	public static CharacterAppearanceSettingSkinLayerModel FromDomain(
		object style,
		double opacity)
	{
		return new CharacterAppearanceSettingSkinLayerModel(
			Convert.ToInt32(style, CultureInfo.InvariantCulture),
			opacity);
	}
}
