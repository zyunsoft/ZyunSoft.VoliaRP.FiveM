using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.HairColor;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;

public sealed record CharacterAppearanceSettingChestHairModel(
	int Style,
	short Color,
	double Opacity)
{
	internal CharacterAppearanceSettingChestHair ToDomain()
	{
		return new CharacterAppearanceSettingChestHair(
			new CharacterAppearanceSettingChestHairStyle(Style),
			new CharacterAppearanceHairColor(Color),
			new CharacterAppearanceFactor(Opacity));
	}

	public static CharacterAppearanceSettingChestHairModel FromDomain(
		CharacterAppearanceSettingChestHair chestHair)
	{
		return new CharacterAppearanceSettingChestHairModel(
			chestHair.Style.Value,
			chestHair.Color.Index,
			chestHair.Opacity.Value);
	}
}
