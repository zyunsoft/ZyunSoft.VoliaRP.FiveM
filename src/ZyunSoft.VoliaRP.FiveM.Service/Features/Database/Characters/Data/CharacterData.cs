namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Змінні typed-дані персонажа.
/// </summary>
public sealed record CharacterData(
	CharacterStatus Status,
	string FirstName,
	string LastName,
	CharacterGender Gender,
	CharacterHeadBlend HeadBlend,
	CharacterFaceFeatures FaceFeatures,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt)
{
	internal static CharacterData CreateDraft(DateTimeOffset now)
	{
		return new CharacterData(
			CharacterStatus.Creating,
			"Ім’я",
			"Прізвище",
			CharacterGender.Male,
			CharacterHeadBlend.CreateDefault(),
			CharacterFaceFeatures.CreateDefault(),
			now,
			now);
	}
}
