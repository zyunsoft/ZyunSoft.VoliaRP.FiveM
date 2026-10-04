using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Код кольору зі спільної палітри зовнішності GTA.
/// </summary>
public readonly record struct CharacterAppearanceColor
{
	/// <summary>Найбільший підтримуваний код кольору.</summary>
	public const short MaximumCode = 63;

	/// <summary>
	/// Створює код кольору та перевіряє його належність до палітри.
	/// </summary>
	/// <param name="value">Код від 0 до 63.</param>
	/// <exception cref="CharacterAppearanceInvalidException">Код кольору виходить за межі палітри.</exception>
	public CharacterAppearanceColor(short value)
	{
		if (value is < 0 or > MaximumCode)
		{
			throw new CharacterAppearanceInvalidException();
		}

		Value = value;
	}

	/// <summary>Перевірений числовий код кольору.</summary>
	public short Value { get; }
}
