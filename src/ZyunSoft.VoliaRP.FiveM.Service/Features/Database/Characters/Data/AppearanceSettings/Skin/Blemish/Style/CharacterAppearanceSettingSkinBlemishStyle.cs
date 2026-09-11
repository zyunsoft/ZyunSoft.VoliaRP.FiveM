using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Style;

/// <summary>
/// Валідований стиль шкірних blemish персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingSkinBlemishStyle
{
	public CharacterAppearanceSettingSkinBlemishStyle(int value)
	{
		if (value is < short.MinValue or > short.MaxValue
			|| !Enum.IsDefined(typeof(CharacterAppearanceSettingSkinBlemishStyleCode), (short)value))
		{
			throw new CharacterAppearanceSettingSkinBlemishStyleInvalidException(
				nameof(CharacterAppearanceSettingSkinBlemishStyle));
		}

		Value = (CharacterAppearanceSettingSkinBlemishStyleCode)value;
	}

	public CharacterAppearanceSettingSkinBlemishStyle(CharacterAppearanceSettingSkinBlemishStyleCode value)
		: this((short)value)
	{
	}

	public static CharacterAppearanceSettingSkinBlemishStyle Default =>
		new(CharacterAppearanceSettingSkinBlemishStyleCode.None);

	public CharacterAppearanceSettingSkinBlemishStyleCode Value { get; }
}
