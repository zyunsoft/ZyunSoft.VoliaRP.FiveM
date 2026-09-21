using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

/// <summary>
/// Змінні дані користувача.
/// </summary>
public sealed class UserData
{
	internal static UserData Create(UserExternalIdentifiers identifiers)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new UserData(identifiers, now, now);
	}

	/// <summary>
	/// Зовнішні ідентифікатори користувача.
	/// </summary>
	public UserExternalIdentifiers ExternalIdentifiers { get; }

	/// <summary>
	/// Час створення користувача.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни користувача.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; internal set; }

	internal UserData(
		UserExternalIdentifiers identifiers,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		ExternalIdentifiers = identifiers;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt < createdAt ? createdAt : updatedAt;
	}
}
