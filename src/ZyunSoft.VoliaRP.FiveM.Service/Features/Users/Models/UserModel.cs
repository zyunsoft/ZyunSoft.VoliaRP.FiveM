using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

/// <summary>
/// Модель користувача для API та відновлення з персісту.
/// </summary>
public class UserModel
{
	public UserModel()
	{
	}

	protected UserModel(UserModel user)
	{
		ArgumentNullException.ThrowIfNull(user);
		UserId = user.UserId;
		FiveM = user.FiveM;
		License = user.License;
		Discord = user.Discord;
		Settings = user.Settings;
		CreatedAt = user.CreatedAt;
		UpdatedAt = user.UpdatedAt;
	}

	public Guid UserId { get; init; }

	public string FiveM { get; init; } = string.Empty;

	public string License { get; init; } = string.Empty;

	public string Discord { get; init; } = string.Empty;

	public Dictionary<string, JsonElement> Settings { get; set; } = new(StringComparer.Ordinal);

	[JsonIgnore]
	public string? SettingsJson { get; set; }

	public DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset UpdatedAt { get; init; }

	internal User ToDomain()
	{
		return new User(
			UserId,
			new UserData(FiveM, License, Discord, CreatedAt, UpdatedAt, Settings));
	}

	internal static UserModel FromDomain(User user)
	{
		ArgumentNullException.ThrowIfNull(user);

		return new UserModel
		{
			UserId = user.Id,
			FiveM = user.Data.FiveM,
			License = user.Data.License,
			Discord = user.Data.Discord,
			Settings = user.Settings,
			CreatedAt = user.Data.CreatedAt,
			UpdatedAt = user.Data.UpdatedAt
		};
	}
}
