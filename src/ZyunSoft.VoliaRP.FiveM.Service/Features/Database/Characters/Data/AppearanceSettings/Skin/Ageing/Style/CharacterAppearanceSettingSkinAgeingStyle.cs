using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Style;

/// <summary>
/// Валідований стиль старіння шкіри персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingSkinAgeingStyle
{
	public CharacterAppearanceSettingSkinAgeingStyle(int value)
	{
		if (value is < short.MinValue or > short.MaxValue
			|| !Enum.IsDefined(typeof(CharacterAppearanceSettingSkinAgeingStyleCode), (short)value))
		{
			throw new CharacterAppearanceSettingSkinAgeingStyleInvalidException(
				nameof(CharacterAppearanceSettingSkinAgeingStyle));
		}

		Value = (CharacterAppearanceSettingSkinAgeingStyleCode)value;
	}

	public CharacterAppearanceSettingSkinAgeingStyle(CharacterAppearanceSettingSkinAgeingStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSettingSkinAgeingStyle Default =>
		new(CharacterAppearanceSettingSkinAgeingStyleCode.None);

	public CharacterAppearanceSettingSkinAgeingStyleCode Value { get; }
}
