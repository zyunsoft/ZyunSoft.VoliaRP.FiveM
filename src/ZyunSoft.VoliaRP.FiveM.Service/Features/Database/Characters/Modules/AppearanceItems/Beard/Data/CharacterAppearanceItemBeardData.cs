namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard.Data;

/// <summary>
/// Агреговані дані beard: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemBeardData(
	CharacterAppearanceItemBeardDefinition Definition,
	CharacterAppearanceItemBeardInstance Instance);
