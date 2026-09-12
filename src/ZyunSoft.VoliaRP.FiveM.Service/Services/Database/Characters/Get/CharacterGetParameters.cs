using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get;

/// <summary>
/// Параметри отримання персонажа разом із предметами зовнішності.
/// </summary>
public sealed record CharacterGetParameters(ItemInstanceId CharacterId);
