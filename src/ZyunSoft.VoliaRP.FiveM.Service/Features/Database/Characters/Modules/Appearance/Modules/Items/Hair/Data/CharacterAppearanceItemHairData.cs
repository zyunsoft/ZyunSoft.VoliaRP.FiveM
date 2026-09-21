
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair.Data;

/// <summary>
/// Агреговані дані hair: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemHairData(
	CharacterAppearanceItemHairDefinition Definition,
	CharacterAppearanceItemHairInstance Instance);
