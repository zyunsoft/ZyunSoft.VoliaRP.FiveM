using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.ChestHair;

/// <summary>
/// Стиль волосся на грудях із допустимого набору GTA V.
/// </summary>
public readonly record struct CharacterAppearanceSettingChestHairStyle
{
	public const int MinValue = 0;
	public const int MaxValue = 16;
	public const int NoneValue = 255;

	[JsonConstructor]
	public CharacterAppearanceSettingChestHairStyle(int value)
	{
		if (value is (< MinValue or > MaxValue) and not NoneValue)
		{
			throw new CharacterAppearanceSettingChestHairStyleInvalidException(
				nameof(CharacterAppearanceSettingChestHairStyle));
		}

		Value = value;
	}

	public static CharacterAppearanceSettingChestHairStyle Default => new(NoneValue);

	public int Value { get; }
}
