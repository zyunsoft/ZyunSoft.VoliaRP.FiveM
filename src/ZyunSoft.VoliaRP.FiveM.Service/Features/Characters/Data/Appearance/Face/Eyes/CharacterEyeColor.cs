namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;

public readonly record struct CharacterEyeColor
{
	public static bool IsNaturalValue(int value)
	{
		return value is >= 0 and <= 8 or 12 or 14;
	}

	public CharacterEyeColor(int value)
	{
		if (value < 0)
		{
			throw new CharacterEyeColorInvalidException();
		}

		Value = value;
	}

	public int Value { get; }
}
