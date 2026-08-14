namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Colors;

public readonly record struct CharacterColorId
{
	public CharacterColorId(int value)
	{
		if (value < 0)
		{
			throw new CharacterColorIdInvalidException();
		}

		Value = value;
	}

	public int Value { get; }
}
