using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Get;

/// <summary>
/// Параметри завантаження appearance-предметів персонажа.
/// </summary>
public sealed record CharacterAppearanceItemsGetParameters(
	ItemInstanceId CharacterId);
