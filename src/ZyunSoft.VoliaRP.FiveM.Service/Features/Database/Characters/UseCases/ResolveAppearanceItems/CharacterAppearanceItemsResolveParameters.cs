using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ResolveAppearanceItems;

/// <summary>
/// Параметри завантаження appearance-предметів персонажа.
/// </summary>
public sealed record CharacterAppearanceItemsResolveParameters(
	ItemInstanceId CharacterId);
