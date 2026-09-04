using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.State;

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
	/// Переводить користувача до вибору персонажа під час підключення.
	/// </summary>
	public void BeginCharacterSelection()
	{
		ChangeLifecycle(UserStateLifecycle.CharacterSelection);
	}

	/// <summary>
	/// Переводить користувача до створення персонажа.
	/// </summary>
	public void BeginCharacterCreation()
	{
		ChangeLifecycle(UserStateLifecycle.CharacterCreation);
	}

	/// <summary>
	/// Переводить користувача до гри.
	/// </summary>
	public void EnterGame()
	{
		ChangeLifecycle(UserStateLifecycle.InGame);
	}

	private void ChangeLifecycle(UserStateLifecycle lifecycle)
	{
		UserState nextState = Data.State.WithLifecycle(lifecycle);
		if (ReferenceEquals(nextState, Data.State))
		{
			return;
		}

		Data.State = nextState;
		Data.UpdatedAt = DateTimeOffset.UtcNow;
	}
}
