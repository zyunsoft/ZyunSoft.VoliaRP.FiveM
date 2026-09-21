
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;

/// <summary>
/// Агреговані дані eyebrow: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemEyebrowData(
	CharacterAppearanceItemEyebrowDefinition Definition,
	CharacterAppearanceItemEyebrowInstance Instance);
