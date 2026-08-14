namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;

public readonly record struct CharacterEyeColor
{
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
