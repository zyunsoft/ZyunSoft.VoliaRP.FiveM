using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Models;

/// <summary>
/// Дані користувача у форматі persistence-рівня.
/// </summary>
internal record UserDataModel
{
	public string FiveM { get; init; } = string.Empty;

	public string License { get; init; } = string.Empty;

	public string Discord { get; init; } = string.Empty;

	public DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset UpdatedAt { get; init; }

	internal static UserDataModel FromDomain(UserData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		return new UserDataModel
		{
			FiveM = data.Identifiers.FiveM,
			License = data.Identifiers.License,
			Discord = data.Identifiers.Discord,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
