
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup.Data;

/// <summary>
/// Агреговані дані makeup: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemMakeupData(
	CharacterAppearanceItemMakeupDefinition Definition,
	CharacterAppearanceItemMakeupInstance Instance);
