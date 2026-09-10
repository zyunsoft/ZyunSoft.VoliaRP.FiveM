namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair.Data;

/// <summary>
/// Агреговані дані hair: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemHairData(
	CharacterAppearanceItemHairDefinition Definition,
	CharacterAppearanceItemHairInstance Instance);
