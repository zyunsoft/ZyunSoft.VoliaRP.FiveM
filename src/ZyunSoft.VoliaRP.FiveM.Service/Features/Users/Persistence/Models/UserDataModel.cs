namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Models;

/// <summary>
/// Дані користувача у форматі persistence-рівня.
/// </summary>
internal record UserDataModel
{
	public string FiveM { get; init; } = string.Empty;

	public string License { get; init; } = string.Empty;

	public string Discord { get; init; } = string.Empty;

	public string StateJson { get; init; } = "{}";

	public long StateRevision { get; init; }

	public DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset UpdatedAt { get; init; }
}
