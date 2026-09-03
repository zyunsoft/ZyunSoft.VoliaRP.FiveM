using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Агрегат користувача FiveM.
/// </summary>
public sealed class User
{
	/// <summary>
	/// Внутрішній ідентифікатор користувача.
	/// </summary>
	public UserId Id { get; }

	/// <summary>
	/// Дані користувача.
	/// </summary>
	public UserData Data { get; }

	internal User(UserId id, UserData data)
	{
		ArgumentNullException.ThrowIfNull(id);
		ArgumentNullException.ThrowIfNull(data);

		Id = id;
		Data = data;
	}

	/// <summary>
	/// Створює нового користувача.
	/// </summary>
	/// <param name="identifiers">Зовнішні ідентифікатори користувача.</param>
	/// <param name="state">Початковий стан користувача.</param>
	/// <returns>Новий агрегат користувача.</returns>
	public static User Create(UserIdentifiers identifiers, UserState? state = null)
	{
		ArgumentNullException.ThrowIfNull(identifiers);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new User(
			new UserId(0),
			new UserData(identifiers, state ?? UserState.Empty, now, now));
	}
}
