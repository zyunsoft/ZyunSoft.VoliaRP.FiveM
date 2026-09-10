namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow.Data;

/// <summary>
/// Агреговані дані eyebrow: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemEyebrowData(
	CharacterAppearanceItemEyebrowDefinition Definition,
	CharacterAppearanceItemEyebrowInstance Instance);
