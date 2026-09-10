using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye;

/// <summary>
/// Валідований колір очей персонажа з палітри GTA.
/// </summary>
public readonly record struct CharacterAppearanceSettingEyeColor
{
	public CharacterAppearanceSettingEyeColor(short value)
	{
		if (!Enum.IsDefined((CharacterAppearanceSettingEyeColorCode)value))
		{
			throw new CharacterAppearanceSettingEyeColorValueInvalidException(
				nameof(CharacterAppearanceSettingEyeColor));
		}

		Value = (CharacterAppearanceSettingEyeColorCode)value;
	}

	public CharacterAppearanceSettingEyeColor(CharacterAppearanceSettingEyeColorCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceSettingEyeColorCode Value { get; }
}
