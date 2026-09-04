using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;

/// <summary>
/// Уніфіковано створює snapshot стану користувача.
/// </summary>
public static class UserStateSnapshotFactory
{
	/// <summary>
	/// Створює snapshot поточного стану користувача.
	/// </summary>
	/// <param name="userId">Ідентифікатор користувача.</param>
	/// <param name="state">Поточний стан користувача.</param>
	/// <param name="updatedAt">Час останньої зміни стану.</param>
	/// <param name="serializerOptions">Налаштування JSON-серіалізації.</param>
	public static StateSnapshot<UserId> Create(
		UserId userId,
		UserState state,
		DateTimeOffset updatedAt,
		JsonSerializerOptions serializerOptions)
	{
		ArgumentNullException.ThrowIfNull(userId);
		ArgumentNullException.ThrowIfNull(state);
		ArgumentNullException.ThrowIfNull(serializerOptions);

		return StateSnapshotFactory.Create(
			"user",
			userId,
			state,
			updatedAt,
			serializerOptions);
	}
}
