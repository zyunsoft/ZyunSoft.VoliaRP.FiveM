namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;

/// <summary>Індекс shape/skin батьківського face preset у моделі.</summary>
public readonly record struct FaceBlendIndex
{
	public FaceBlendIndex(int value)
	{
		if (value < 0)
		{
			throw new FaceBlendIndexInvalidException();
		}

		Value = value;
	}

	public int Value { get; }
}
