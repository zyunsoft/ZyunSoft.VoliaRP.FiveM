using ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Appearance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;

/// <summary>Налаштування волосся та волосся на обличчі персонажа.</summary>
public sealed record CharacterHair
{
	public CharacterHair(
		int style = 0,
		int color = 0,
		int highlight = 0,
		int eyebrowStyle = 0,
		int eyebrowColor = 0,
		int beardStyle = -1,
		int beardColor = 0,
		float beardOpacity = 1f)
	{
		if (!HairStyleCollection.ContainsRuntimeValue(style)
			|| color is < 0 or > 63
			|| highlight is < 0 or > 63
			|| !EyebrowStyleCollection.ContainsRuntimeValue(eyebrowStyle)
			|| eyebrowColor is < 0 or > 63
			|| !BeardStyleCollection.ContainsRuntimeValue(beardStyle)
			|| beardColor is < 0 or > 63
			|| !float.IsFinite(beardOpacity)
			|| beardOpacity is < 0f or > 1f)
		{
			throw new CharacterHairInvalidException();
		}

		Style = style;
		Color = color;
		Highlight = highlight;
		EyebrowStyle = eyebrowStyle;
		EyebrowColor = eyebrowColor;
		BeardStyle = beardStyle;
		BeardColor = beardColor;
		BeardOpacity = beardOpacity;
	}

	public int Style { get; }
	public int Color { get; }
	public int Highlight { get; }
	public int EyebrowStyle { get; }
	public int EyebrowColor { get; }
	public int BeardStyle { get; }
	public int BeardColor { get; }
	public float BeardOpacity { get; }
}
