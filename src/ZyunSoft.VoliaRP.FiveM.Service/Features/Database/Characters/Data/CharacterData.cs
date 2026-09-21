using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;

/// <summary>
/// Змінні typed-дані персонажа.
/// </summary>
public sealed record CharacterData(
	CharacterName Name,
	CharacterGender Gender,
	CharacterStatus Status,
	CharacterPosition Position,
	CharacterAppearanceSettings AppearanceSettings,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt)
{
	internal static CharacterData Create(
		DateTimeOffset now,
		CharacterGender gender = CharacterGender.Male)
	{
		return new CharacterData(
			CharacterName.CreateDefault(gender),
			gender,
			CharacterStatus.Creating,
			CharacterPosition.Default,
			CharacterAppearanceSettings.CreateDefault(gender),
			now,
			now);
	}
}
