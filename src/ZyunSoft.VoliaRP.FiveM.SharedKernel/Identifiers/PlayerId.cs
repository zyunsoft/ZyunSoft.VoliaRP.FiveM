namespace ZyunSoft.VoliaRP.FiveM.SharedKernel.Identifiers;

public readonly record struct PlayerId
{
	public PlayerId(int value)
	{
		if (value <= 0)
		{
			throw new ArgumentOutOfRangeException(nameof(value), value, "Ідентифікатор гравця має бути додатним.");
		}

		Value = value;
	}

	public int Value { get; }
}
