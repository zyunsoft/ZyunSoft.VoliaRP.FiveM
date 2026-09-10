using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Style;

/// <summary>
/// Валідований стиль complexion шкіри персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingSkinComplexionStyle
{
	public CharacterAppearanceSettingSkinComplexionStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSettingSkinComplexionStyleCode), value))
		{
			throw new CharacterAppearanceSettingSkinComplexionStyleInvalidException(
				nameof(CharacterAppearanceSettingSkinComplexionStyle));
		}

		Value = (CharacterAppearanceSettingSkinComplexionStyleCode)value;
	}

	public CharacterAppearanceSettingSkinComplexionStyle(CharacterAppearanceSettingSkinComplexionStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSettingSkinComplexionStyle Default =>
		new(CharacterAppearanceSettingSkinComplexionStyleCode.None);

	public CharacterAppearanceSettingSkinComplexionStyleCode Value { get; }
}
