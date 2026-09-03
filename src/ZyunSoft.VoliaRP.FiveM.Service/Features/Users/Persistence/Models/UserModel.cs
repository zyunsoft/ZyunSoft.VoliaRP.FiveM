namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Models;

/// <summary>
/// Повна модель користувача у форматі persistence-рівня.
/// </summary>
internal sealed record UserModel : UserDataModel
{
	public long Id { get; init; }
}
