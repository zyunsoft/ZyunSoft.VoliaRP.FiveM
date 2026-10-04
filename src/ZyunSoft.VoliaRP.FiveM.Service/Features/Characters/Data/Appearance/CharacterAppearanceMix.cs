using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Коефіцієнт змішування параметрів зовнішності від 0 до 1.
/// </summary>
public readonly record struct CharacterAppearanceMix
{
	/// <summary>Початкове значення коефіцієнта.</summary>
	public static CharacterAppearanceMix Default => default;

	/// <summary>
	/// Створює коефіцієнт змішування та перевіряє його межі.
	/// </summary>
	/// <param name="value">Значення від 0 до 1.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Коефіцієнт виходить за допустимі межі.</exception>
	public CharacterAppearanceMix(double value)
	{
		if (!double.IsFinite(value) || value is < 0 or > 1)
		{
			throw new CharacterAppearanceInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірений коефіцієнт змішування.</summary>
	public double Value { get; }
}
