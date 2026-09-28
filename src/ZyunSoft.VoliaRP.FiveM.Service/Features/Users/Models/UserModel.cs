using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;

/// <summary>
/// Повна модель користувача у форматі persistence-рівня.
/// </summary>
public class UserModel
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
				FiveM,
				License,
				Discord,
				CreatedAt,
				UpdatedAt));
	}

	internal static UserModel FromDomain(User user)
	{
		ArgumentNullException.ThrowIfNull(user);

		return new UserModel
		{
			Id = user.Id.Value,
			FiveM = user.Data.FiveM,
			License = user.Data.License,
			Discord = user.Data.Discord,
			CreatedAt = user.Data.CreatedAt,
			UpdatedAt = user.Data.UpdatedAt
		};
	}
}
