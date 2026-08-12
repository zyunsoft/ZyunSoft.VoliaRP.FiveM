namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
/// <summary>
/// Aggregate root локального користувача Service.
/// </summary>
public sealed class User
{
	private User(
		long id,
		UserData data)
	{
		if (data is null)
		{
			throw new UserDataRequiredException();
		}

		if (data.ExternalId == Guid.Empty)
		{
			throw new UserExternalIdRequiredException();
		}

		if (id < 0)
		{
			throw new UserIdMustBeNonNegativeException();
		}

		Id = id;
		Data = data;
	}

	public long Id { get; }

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

		if (Data.ExternalId != data.ExternalId ||
			(Data.SocialClubId is not null && data.SocialClubId is not null && Data.SocialClubId != data.SocialClubId) ||
			(Data.DiscordId is not null && data.DiscordId is not null && Data.DiscordId != data.DiscordId))
		{
			throw new UserDataMismatchException();
		}

		return Restore(
			Id,
			new UserData(
				Data.ExternalId,
				Data.SocialClubId ?? data.SocialClubId,
				Data.DiscordId ?? data.DiscordId));
	}

	public static User Create(UserData data)
	{
		return new User(id: 0, data);
	}

	internal static User Restore(
		long id,
		UserData data)
	{
		return new User(id, data);
	}
}

/// <summary>
/// Дані локального користувача, які не містять локальний aggregate id.
/// </summary>
public sealed record UserData(
	Guid ExternalId,
	string? SocialClubId,
	string? DiscordId);
