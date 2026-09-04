using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;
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
				new UserState(
					StateJsonSerializer.DeserializeEnum(
						model.StateJson,
						UserState.LifecyclePropertyName,
						UserStateLifecycle.CharacterSelection),
					StateJsonSerializer.Deserialize(model.StateJson, UserState.ReservedProperties),
					model.StateRevision),
				model.CreatedAt,
				model.UpdatedAt));
	}

	internal static UserDataModel ToDataModel(
		UserData data,
		JsonSerializerOptions serializerOptions)
	{
		ArgumentNullException.ThrowIfNull(data);
		ArgumentNullException.ThrowIfNull(serializerOptions);

		return new UserDataModel
		{
			FiveM = data.Identifiers.FiveM,
			License = data.Identifiers.License,
			Discord = data.Identifiers.Discord,
			StateJson = StateJsonSerializer.Serialize(
				data.State,
				serializerOptions),
			StateRevision = data.State.Revision,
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
			StateJson = model.StateJson,
			StateRevision = model.StateRevision,
			CreatedAt = model.CreatedAt,
			UpdatedAt = model.UpdatedAt
		};
	}
}
