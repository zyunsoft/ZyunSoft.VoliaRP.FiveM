namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;

public sealed record CharacterAppearanceSettingChestHairModel(
	int Style,
	short Color,
	double Opacity)
{
	public static CharacterAppearanceSettingChestHairModel FromDomain(
		CharacterAppearanceSettingChestHair chestHair)
	{
		return new CharacterAppearanceSettingChestHairModel(
			chestHair.Style.Value,
			chestHair.Color.Index,
			chestHair.Opacity.Value);
	}
}
