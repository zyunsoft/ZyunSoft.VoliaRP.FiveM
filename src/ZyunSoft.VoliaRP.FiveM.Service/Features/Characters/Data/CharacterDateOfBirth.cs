using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Дата народження персонажа та перевірка допустимого віку.
/// </summary>
public sealed record CharacterDateOfBirth
{
	public DateOnly Value { get; }

	private CharacterDateOfBirth(DateOnly value)
	{
		Value = value;
	}

	public CharacterDateOfBirth(DateOnly value, DateOnly today) : this(value)
	{
		if (value > today || value < today.AddYears(-100))
		{
			throw new CharacterDateOfBirthInvalidException();
		}
	}

	/// <summary>
	/// Відновлює дату народження зі збережених даних без повторної перевірки вікової межі.
	/// </summary>
	internal static CharacterDateOfBirth Restore(DateOnly value)
	{
		return new(value);
	}

	/// <summary>
	/// Створює стандартну дату народження для 25-річного персонажа.
	/// </summary>
	public static CharacterDateOfBirth DefaultFor(DateOnly today)
	{
		return new(today.AddYears(-25), today);
	}
}
