using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

/// <summary>
/// Змінні дані користувача.
/// </summary>
public sealed class UserData
{
	internal static UserData Create(
		UserIdentifiers identifiers,
		UserState? state = null)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new UserData(identifiers, state ?? UserState.Initial, now, now);
	}

	/// <summary>
	/// Зовнішні ідентифікатори користувача.
	/// </summary>
	public UserIdentifiers Identifiers { get; }

	/// <summary>
	/// Розширюваний стан користувача.
	/// </summary>
	public UserState State { get; internal set; }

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
		UserState state,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt)
	{
		ArgumentNullException.ThrowIfNull(identifiers);
		ArgumentNullException.ThrowIfNull(state);

		Identifiers = identifiers;
		State = state;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt < createdAt ? createdAt : updatedAt;
	}
}
