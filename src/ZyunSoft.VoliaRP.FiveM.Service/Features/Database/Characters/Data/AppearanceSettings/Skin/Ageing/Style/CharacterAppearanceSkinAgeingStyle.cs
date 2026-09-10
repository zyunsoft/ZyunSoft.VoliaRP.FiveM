using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Style;

/// <summary>
/// Валідований стиль старіння шкіри персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinAgeingStyle
{
	public CharacterAppearanceSkinAgeingStyle(int value)
	{
		if (!Enum.IsDefined(typeof(CharacterAppearanceSkinAgeingStyleCode), value))
		{
			throw new CharacterAppearanceSkinAgeingStyleInvalidException(
				nameof(CharacterAppearanceSkinAgeingStyle));
		}

		Value = (CharacterAppearanceSkinAgeingStyleCode)value;
	}

	public CharacterAppearanceSkinAgeingStyle(CharacterAppearanceSkinAgeingStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSkinAgeingStyle Default =>
		new(CharacterAppearanceSkinAgeingStyleCode.None);

	public CharacterAppearanceSkinAgeingStyleCode Value { get; }
}
