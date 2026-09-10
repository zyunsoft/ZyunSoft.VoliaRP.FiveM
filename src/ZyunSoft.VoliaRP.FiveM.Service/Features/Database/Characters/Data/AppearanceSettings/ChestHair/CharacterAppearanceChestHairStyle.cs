using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair;

/// <summary>
/// Стиль волосся на грудях із допустимого набору GTA V.
/// </summary>
public readonly record struct CharacterAppearanceChestHairStyle
{
	public const int MinValue = 0;
	public const int MaxValue = 16;
	public const int NoneValue = 255;

	public CharacterAppearanceChestHairStyle(int value)
	{
		if (value is (< MinValue or > MaxValue) and not NoneValue)
		{
			throw new CharacterAppearanceChestHairStyleInvalidException(
				nameof(CharacterAppearanceChestHairStyle));
		}

		Value = value;
	}

	public static CharacterAppearanceChestHairStyle Default => new(NoneValue);

	public int Value { get; }
}
