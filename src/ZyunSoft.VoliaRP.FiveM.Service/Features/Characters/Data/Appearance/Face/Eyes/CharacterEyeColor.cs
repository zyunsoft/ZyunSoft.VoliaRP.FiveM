namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;

public readonly record struct CharacterEyeColor
{
	public static bool IsAvailableValue(int value)
	{
		return value is >= 0 and <= 31;
	}

	public CharacterEyeColor(int value)
	{
		if (!IsAvailableValue(value))
		{
			throw new CharacterEyeColorInvalidException();
		}

		Value = value;
	}

	public int Value { get; }
}
