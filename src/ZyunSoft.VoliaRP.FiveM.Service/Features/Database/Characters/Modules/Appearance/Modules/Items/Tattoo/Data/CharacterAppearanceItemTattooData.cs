using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;

/// <summary>
/// Агреговані дані tattoo: визначення та екземпляр.
/// </summary>
public sealed record CharacterAppearanceItemTattooData(
	CharacterAppearanceItemTattooDefinition Definition,
	CharacterAppearanceItemTattooInstance Instance);
