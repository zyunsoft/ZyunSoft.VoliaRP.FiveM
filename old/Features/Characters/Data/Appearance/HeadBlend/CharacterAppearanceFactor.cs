using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.HeadBlend;

/// <summary>
/// Нормалізований коефіцієнт параметра зовнішності в діапазоні від 0 до 1.
/// </summary>
public readonly record struct CharacterAppearanceFactor
{
	[JsonConstructor]
	public CharacterAppearanceFactor(double value)
	{
		if (!double.IsFinite(value) || value < 0 || value > 1)
		{
			throw new CharacterAppearanceFactorInvalidException(nameof(CharacterAppearanceFactor));
		}

		Value = value;
	}

	public static CharacterAppearanceFactor Zero => new(0);

	public double Value { get; }
}
