using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor;

/// <summary>
/// Нормалізований коефіцієнт параметра зовнішності в діапазоні від 0 до 1.
/// </summary>
public readonly record struct CharacterAppearanceFactor
{
	public CharacterAppearanceFactor(double value)
	{
		if (!double.IsFinite(value) || value < 0 || value > 1)
		{
			throw new CharacterAppearanceFactorValueInvalidException(nameof(CharacterAppearanceFactor));
		}

		Value = value;
	}

	public static CharacterAppearanceFactor Zero => new(0);

	public double Value { get; }
}
