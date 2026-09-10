using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Mole;

/// <summary>
/// Валідований стиль родимок і веснянок персонажа.
/// </summary>
public readonly record struct CharacterAppearanceSkinMoleStyle
{
	public const int MinValue = 0;
	public const int MaxValue = 17;
	public const int NoneValue = 255;

	public CharacterAppearanceSkinMoleStyle(int value)
	{
		if (value is (< MinValue or > MaxValue) and not NoneValue)
		{
			throw new CharacterAppearanceSkinMoleStyleInvalidException(
				nameof(CharacterAppearanceSkinMoleStyle));
		}

		Value = value;
	}

	public static CharacterAppearanceSkinMoleStyle Default => new(NoneValue);

	public int Value { get; }
}
