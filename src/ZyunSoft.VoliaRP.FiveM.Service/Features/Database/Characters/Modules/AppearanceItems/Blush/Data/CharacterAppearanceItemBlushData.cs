namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush.Data;

/// <summary>
/// Агреговані дані blush: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemBlushData(
	CharacterAppearanceItemBlushDefinition Definition,
	CharacterAppearanceItemBlushInstance Instance);
