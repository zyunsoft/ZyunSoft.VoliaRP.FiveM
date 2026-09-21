
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard.Data;

/// <summary>
/// Агреговані дані beard: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemBeardData(
	CharacterAppearanceItemBeardDefinition Definition,
	CharacterAppearanceItemBeardInstance Instance);
