using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users;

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
}
