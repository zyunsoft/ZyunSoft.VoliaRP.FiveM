using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;

/// <summary>
/// Валідований стиль body blemish персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSettingSkinBodyBlemishStyle
{
	public const int MinValue = 0;
	public const int MaxValue = 11;
	public const int NoneValue = 255;

	public CharacterAppearanceSettingSkinBodyBlemishStyle(int value)
	{
		if (value is (< MinValue or > MaxValue) and not NoneValue)
		{
			throw new CharacterAppearanceSettingSkinBodyBlemishStyleInvalidException(
				nameof(CharacterAppearanceSettingSkinBodyBlemishStyle));
		}

		Value = value;
	}

	public static CharacterAppearanceSettingSkinBodyBlemishStyle Default => new(NoneValue);

	public int Value { get; }
}
