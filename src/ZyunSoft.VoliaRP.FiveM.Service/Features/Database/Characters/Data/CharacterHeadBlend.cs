namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Параметри змішування батьківських облич персонажа.
/// </summary>
public sealed record CharacterHeadBlend(
	int ShapeFirst,
	int ShapeSecond,
	int ShapeThird,
	int SkinFirst,
	int SkinSecond,
	int SkinThird,
	double ShapeMix,
	double SkinMix,
	double ThirdMix)
{
	internal static CharacterHeadBlend CreateDefault()
	{
		return new CharacterHeadBlend(0, 0, 0, 0, 0, 0, 0, 0, 0);
	}
}
