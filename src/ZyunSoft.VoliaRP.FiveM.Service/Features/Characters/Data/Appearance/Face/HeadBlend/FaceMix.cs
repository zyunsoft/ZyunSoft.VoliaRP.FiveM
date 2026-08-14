namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;

/// <summary>Нормалізований коефіцієнт змішування обличчя в діапазоні 0..1.</summary>
public readonly record struct FaceMix
{
	public FaceMix(float value)
	{
		if (value is < 0f or > 1f)
		{
			throw new FaceMixValueOutOfRangeException();
		}

		Value = value;
	}

	public float Value { get; }
}
