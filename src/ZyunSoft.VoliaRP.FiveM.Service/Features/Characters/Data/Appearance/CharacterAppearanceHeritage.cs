using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Індекс предка для змішування форми обличчя або тону шкіри.
/// </summary>
public readonly record struct CharacterAppearanceHeritage
{
	/// <summary>Найбільший підтримуваний індекс предка.</summary>
	public const int MaximumIndex = 45;

	/// <summary>
	/// Створює індекс предка та перевіряє його межі.
	/// </summary>
	/// <param name="value">Індекс від 0 до 45.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Індекс не підтримується.</exception>
	public CharacterAppearanceHeritage(int value)
	{
		if (value is < 0 or > MaximumIndex)
		{
			throw new CharacterAppearanceInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірений індекс предка.</summary>
	public int Value { get; }
}
