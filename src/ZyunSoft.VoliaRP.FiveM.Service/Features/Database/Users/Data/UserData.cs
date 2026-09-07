using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

/// <summary>
/// Змінні дані користувача.
/// </summary>
public sealed class UserData
{
	internal static UserData Create(UserIdentifiers identifiers)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new UserData(identifiers, now, now);
	}

	/// <summary>
	/// Зовнішні ідентифікатори користувача.
	/// </summary>
	public UserIdentifiers Identifiers { get; }

	/// <summary>
	/// Час створення користувача.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни користувача.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; internal set; }

	internal UserData(
		UserIdentifiers identifiers,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		Identifiers = identifiers;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt < createdAt ? createdAt : updatedAt;
	}
}
