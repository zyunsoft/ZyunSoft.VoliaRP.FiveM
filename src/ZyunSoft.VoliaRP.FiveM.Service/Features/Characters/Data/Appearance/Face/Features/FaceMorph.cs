namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Features;

/// <summary>Нормалізований morph-параметр обличчя в діапазоні -1..1.</summary>
public readonly record struct FaceMorph
{
	public FaceMorph(float value)
	{
		if (value is < -1f or > 1f)
		{
			throw new FaceMorphValueOutOfRangeException();
		}

		Value = value;
	}

	public float Value { get; }
}
