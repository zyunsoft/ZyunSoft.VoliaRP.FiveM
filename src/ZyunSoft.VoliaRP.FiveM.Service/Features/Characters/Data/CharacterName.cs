using System.Text.RegularExpressions;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Ім’я та прізвище персонажа.
/// </summary>
public sealed record CharacterName
{
	private static readonly Regex UkrainianNamePattern = new(
		"\\A[А-ЩЬЮЯЄІЇҐа-щьюяєіїґ]+(?:['’ʼ-][А-ЩЬЮЯЄІЇҐа-щьюяєіїґ]+)*\\z",
		RegexOptions.CultureInvariant | RegexOptions.NonBacktracking);
	/// <summary>
	/// Повертає стандартне ім’я для статі персонажа.
	/// </summary>
	/// <param name="gender">Стать персонажа.</param>
	/// <returns>Стандартне ім’я персонажа.</returns>
	/// <exception cref="CharacterGenderInvalidException">Стать персонажа некоректна.</exception>
	public static CharacterName DefaultFor(CharacterGender gender)
	{
		return gender switch
		{
			CharacterGender.Male => new("Тарас", "Шевченко"),
			CharacterGender.Female => new("Леся", "Українка"),
			_ => throw new CharacterGenderInvalidException()
		};
	}

	/// <summary>
	/// Створює ім’я персонажа.
	/// </summary>
	/// <param name="firstName">Ім’я.</param>
	/// <param name="lastName">Прізвище.</param>
	public CharacterName(string firstName, string lastName)
	{
		ArgumentNullException.ThrowIfNull(firstName);
		ArgumentNullException.ThrowIfNull(lastName);
		if (string.IsNullOrWhiteSpace(firstName) || string.IsNullOrWhiteSpace(lastName))
		{
			throw new CharacterNameInvalidException();
		}

		var normalizedFirstName = firstName.Trim();
		var normalizedLastName = lastName.Trim();
		if (normalizedFirstName.Length > 64 || normalizedLastName.Length > 64
			|| !UkrainianNamePattern.IsMatch(normalizedFirstName) || !UkrainianNamePattern.IsMatch(normalizedLastName))
		{
			throw new CharacterNameInvalidException();
		}

		FirstName = normalizedFirstName;
		LastName = normalizedLastName;
	}

	/// <summary>
	/// Ім’я персонажа.
	/// </summary>
	public string FirstName { get; }

	/// <summary>
	/// Прізвище персонажа.
	/// </summary>
	public string LastName { get; }
}
