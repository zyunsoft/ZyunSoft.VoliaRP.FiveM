using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Eye;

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

	[JsonConstructor]
	public CharacterAppearanceSettingEyeColor(CharacterAppearanceSettingEyeColorCode value)
		: this((short)value)
	{
	}

	public CharacterAppearanceSettingEyeColorCode Value { get; }
}
