using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identity;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.GetList;

/// <summary>
/// Параметри отримання персонажів користувача.
/// </summary>
public sealed record CharacterGetListParameters(UserId UserId);
