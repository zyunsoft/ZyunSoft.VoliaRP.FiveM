namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup.Data;

/// <summary>
/// Агреговані дані makeup: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemMakeupData(
	CharacterAppearanceItemMakeupDefinition Definition,
	CharacterAppearanceItemMakeupInstance Instance);
