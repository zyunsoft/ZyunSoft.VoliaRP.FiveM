using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// Перетворює persistence-моделі користувача в доменні типи та назад.
/// </summary>
internal static class UserMapper
{
	internal static User ToDomain(UserModel model)
	{
		ArgumentNullException.ThrowIfNull(model);

		return new User(
			new UserId(model.Id),
			new UserData(
				new UserIdentifiers(model.FiveM, model.License, model.Discord),
				model.CreatedAt,
				model.UpdatedAt));
	}

	internal static UserDataModel ToDataModel(UserData data)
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

	internal static UserModel ToModel(UserDataModel model, long id)
	{
		ArgumentNullException.ThrowIfNull(model);

		return new UserModel
		{
			Id = id,
			FiveM = model.FiveM,
			License = model.License,
			Discord = model.Discord,
			CreatedAt = model.CreatedAt,
			UpdatedAt = model.UpdatedAt
		};
	}
}
