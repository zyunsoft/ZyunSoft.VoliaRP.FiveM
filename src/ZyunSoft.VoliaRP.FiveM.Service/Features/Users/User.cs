
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
/// <summary>
/// Aggregate root локального користувача Service.
/// </summary>
public sealed class User
{
	private User(
		UserId id,
		UserData data)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		if (data.IdentityUserId.Value == Guid.Empty)
		{
			throw new UserIdentityUserIdRequiredException();
		}

		if (string.IsNullOrWhiteSpace(data.DiscordId.Value))
		{
			throw new UserDiscordIdRequiredException();
		}

		if (id.Value < 0)
		{
			throw new UserIdMustBeNonNegativeException();
		}

		Id = id;
		Data = data;
	}

	public UserId Id { get; }

	public UserData Data { get; }

	/// <summary>
	/// Перевіряє, чи відповідають передані дані стану агрегату.
	/// </summary>
	public bool HasSameData(UserData data)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		return Data == data;
	}

	/// <summary>
	/// Доповнює незаповнені зовнішні ідентифікатори без можливості їх підміни.
	/// </summary>
	public User MergeData(UserData data)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		if (Data.IdentityUserId != data.IdentityUserId ||
			(Data.SocialClubId is not null && data.SocialClubId is not null && Data.SocialClubId != data.SocialClubId) ||
			Data.DiscordId != data.DiscordId)
		{
			throw new UserDataMismatchException();
		}

		return Restore(
			Id,
			new UserData(
				Data.IdentityUserId,
				Data.SocialClubId ?? data.SocialClubId,
				Data.DiscordId));
	}

	public static User Create(UserData data)
	{
		return new User(new UserId(0), data);
	}

	internal static User Restore(
		UserId id,
		UserData data)
	{
		return new User(id, data);
	}
}

/// <summary>
/// Дані локального користувача, які не містять локальний aggregate id.
/// </summary>
public sealed record UserData(
	[property: JsonPropertyName("identityUserId")] IdentityUserId IdentityUserId,
	SocialClubId? SocialClubId,
	DiscordId DiscordId);
