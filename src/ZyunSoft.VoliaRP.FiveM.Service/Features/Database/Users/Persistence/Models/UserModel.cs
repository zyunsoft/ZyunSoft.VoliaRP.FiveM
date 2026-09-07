using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Persistence.Models;

/// <summary>
/// Повна модель користувача у форматі persistence-рівня.
/// </summary>
internal sealed record UserModel : UserDataModel
{
	public long Id { get; init; }

	internal User ToDomain()
	{
		return new User(
			new UserId(Id),
			new UserData(
				new UserIdentifiers(FiveM, License, Discord),
				CreatedAt,
				UpdatedAt));
	}

	internal static UserModel FromDomain(UserData data, long id)
	{
		ArgumentNullException.ThrowIfNull(data);

		return new UserModel
		{
			Id = id,
			FiveM = data.Identifiers.FiveM,
			License = data.Identifiers.License,
			Discord = data.Identifiers.Discord,
			CreatedAt = data.CreatedAt,
			UpdatedAt = data.UpdatedAt
		};
	}
}
