namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.Identity;

/// <summary>
/// Ідентифікаційні дані персонажа.
/// </summary>
public sealed record CharacterIdentity(
	string FirstName,
	string LastName,
	CharacterGender Gender)
{
	internal static CharacterIdentity CreateDefault(CharacterGender gender = CharacterGender.Male)
	{
		return new CharacterIdentity(
			"Ім’я",
			"Прізвище",
			gender);
	}
}
