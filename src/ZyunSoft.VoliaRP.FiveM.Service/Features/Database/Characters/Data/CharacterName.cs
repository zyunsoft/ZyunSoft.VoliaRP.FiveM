namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Ім’я та прізвище персонажа.
/// </summary>
public readonly record struct CharacterName(
	string FirstName,
	string LastName)
{
	internal static CharacterName CreateDefault(CharacterGender gender)
	{
		return gender switch
		{
			CharacterGender.Male => new CharacterName("Тарас", "Шевченко"),
			CharacterGender.Female => new CharacterName("Ліна", "Костенко"),
			_ => throw new ArgumentOutOfRangeException(nameof(gender), gender, "Невідома стать персонажа.")
		};
	}
}
