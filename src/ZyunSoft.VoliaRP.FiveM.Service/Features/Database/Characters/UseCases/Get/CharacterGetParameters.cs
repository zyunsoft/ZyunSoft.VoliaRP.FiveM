using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get;

/// <summary>
/// Параметри отримання персонажа разом із предметами зовнішності.
/// </summary>
public sealed record CharacterGetParameters(ItemInstanceId CharacterId);
