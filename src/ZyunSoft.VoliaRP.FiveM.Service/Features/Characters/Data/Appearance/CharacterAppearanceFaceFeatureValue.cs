using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Нормалізоване значення риси обличчя в діапазоні від -1 до 1.
/// </summary>
public readonly record struct CharacterAppearanceFaceFeatureValue
{
	/// <summary>Нейтральне значення риси обличчя.</summary>
	public static CharacterAppearanceFaceFeatureValue Neutral => default;

	/// <summary>
	/// Створює значення риси обличчя та перевіряє його межі.
	/// </summary>
	/// <param name="value">Значення від -1 до 1.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Значення виходить за допустимі межі.</exception>
	public CharacterAppearanceFaceFeatureValue(double value)
	{
		if (!double.IsFinite(value) || value is < -1 or > 1)
		{
			throw new CharacterAppearanceInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірене значення риси обличчя.</summary>
	public double Value { get; }
}
