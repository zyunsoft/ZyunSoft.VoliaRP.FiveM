using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Eye;

/// <summary>
/// Валідований колір очей персонажа з палітри GTA.
/// </summary>
public readonly record struct CharacterAppearanceEyeColorSetting
{
	public CharacterAppearanceEyeColorSetting(short value)
	{
		if (!Enum.IsDefined((CharacterAppearanceEyeColorCode)value))
		{
			throw new CharacterAppearanceEyeColorSettingValueInvalidException(
				nameof(CharacterAppearanceEyeColorSetting));
		}

		Value = (CharacterAppearanceEyeColorCode)value;
	}

	public CharacterAppearanceEyeColorSetting(CharacterAppearanceEyeColorCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceEyeColorCode Value { get; }
}
