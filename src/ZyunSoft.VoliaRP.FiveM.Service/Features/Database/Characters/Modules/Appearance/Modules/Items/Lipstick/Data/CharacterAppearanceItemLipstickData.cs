
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick.Data;

/// <summary>
/// Агреговані дані lipstick: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemLipstickData(
	CharacterAppearanceItemLipstickDefinition Definition,
	CharacterAppearanceItemLipstickInstance Instance);
