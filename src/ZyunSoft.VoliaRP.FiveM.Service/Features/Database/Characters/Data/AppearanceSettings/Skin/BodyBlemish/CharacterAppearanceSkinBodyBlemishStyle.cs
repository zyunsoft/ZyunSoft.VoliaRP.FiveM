using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.BodyBlemish;

/// <summary>
/// Валідований стиль body blemish персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinBodyBlemishStyle
{
	public const int MinValue = 0;
	public const int MaxValue = 11;
	public const int NoneValue = 255;

	public CharacterAppearanceSkinBodyBlemishStyle(int value)
	{
		if (value is (< MinValue or > MaxValue) and not NoneValue)
		{
			throw new CharacterAppearanceSkinBodyBlemishStyleInvalidException(
				nameof(CharacterAppearanceSkinBodyBlemishStyle));
		}

		Value = value;
	}

	public static CharacterAppearanceSkinBodyBlemishStyle Default => new(NoneValue);

	public int Value { get; }
}
