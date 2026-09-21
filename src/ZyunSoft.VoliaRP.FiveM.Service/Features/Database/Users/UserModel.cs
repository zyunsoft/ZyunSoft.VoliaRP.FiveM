using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identity;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;

/// <summary>
/// Повна модель користувача у форматі persistence-рівня.
/// </summary>
internal sealed record UserModel
{
	public long Id { get; init; }

	public string FiveM { get; init; } = string.Empty;

	public string License { get; init; } = string.Empty;

	public string Discord { get; init; } = string.Empty;

	public DateTimeOffset CreatedAt { get; init; }

	public DateTimeOffset UpdatedAt { get; init; }

	internal User ToDomain()
	{
		return new User(
			new UserId(Id),
			new UserData(
				new UserExternalIdentifiers(FiveM, License, Discord),
				CreatedAt,
				UpdatedAt));
	}

	internal static UserModel FromDomain(UserData data, long id)
	{
		ArgumentNullException.ThrowIfNull(data);

		return new UserModel
		{
			Id = id,
			FiveM = data.ExternalIdentifiers.FiveM,
			License = data.ExternalIdentifiers.License,
			Discord = data.ExternalIdentifiers.Discord,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}

	internal static UserModel FromData(UserData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		return new UserModel
		{
			FiveM = data.ExternalIdentifiers.FiveM,
			License = data.ExternalIdentifiers.License,
			Discord = data.ExternalIdentifiers.Discord,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
