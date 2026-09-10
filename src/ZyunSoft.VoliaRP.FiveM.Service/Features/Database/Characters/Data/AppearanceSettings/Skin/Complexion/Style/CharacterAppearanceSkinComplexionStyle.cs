using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Style;

/// <summary>
/// Валідований стиль complexion шкіри персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinComplexionStyle
{
	public CharacterAppearanceSkinComplexionStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSkinComplexionStyleCode), value))
		{
			throw new CharacterAppearanceSkinComplexionStyleInvalidException(
				nameof(CharacterAppearanceSkinComplexionStyle));
		}

		Value = (CharacterAppearanceSkinComplexionStyleCode)value;
	}

	public CharacterAppearanceSkinComplexionStyle(CharacterAppearanceSkinComplexionStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSkinComplexionStyle Default =>
		new(CharacterAppearanceSkinComplexionStyleCode.None);

	public CharacterAppearanceSkinComplexionStyleCode Value { get; }
}
