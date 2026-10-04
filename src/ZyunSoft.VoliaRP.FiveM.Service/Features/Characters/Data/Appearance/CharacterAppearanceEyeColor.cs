using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Код кольору очей персонажа.
/// </summary>
public readonly record struct CharacterAppearanceEyeColor
{
	/// <summary>Найбільший підтримуваний код кольору очей.</summary>
	public const short MaximumCode = 31;

	/// <summary>
	/// Створює код кольору очей та перевіряє його межі.
	/// </summary>
	/// <param name="value">Код від 0 до 31.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Код кольору очей виходить за допустимі межі.</exception>
	public CharacterAppearanceEyeColor(short value)
	{
		if (value is < 0 or > MaximumCode)
		{
			throw new CharacterAppearanceInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірений код кольору очей.</summary>
	public short Value { get; }
}
