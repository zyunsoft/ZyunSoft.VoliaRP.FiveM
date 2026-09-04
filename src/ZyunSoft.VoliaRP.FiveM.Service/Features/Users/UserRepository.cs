using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Базовий репозиторій агрегатів користувачів.
/// </summary>
public abstract class UserRepository
{
	/// <summary>
	/// Знаходить користувача за внутрішнім ідентифікатором.
	/// </summary>
	public abstract Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить користувача за повною комбінацією зовнішніх ідентифікаторів.
	/// </summary>
	public abstract Task<User?> FindByIdentifiersAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить користувача, якому належить хоча б один ідентифікатор.
	/// </summary>
	public abstract Task<User?> FindByAnyIdentifierAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає агрегат користувача.
	/// </summary>
	/// <param name="user">Агрегат користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Ідентифікатор збереженого користувача.</returns>
	public Task<UserId> SaveAsync(
		User user,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);

		return SaveAsync(
			user.Data,
			user.Id,
			cancellationToken);
	}

	/// <summary>
	/// Зберігає дані користувача.
	/// </summary>
	/// <param name="data">Дані користувача.</param>
	/// <param name="id">Ідентифікатор існуючого користувача або <see langword="null"/> для нового.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Ідентифікатор збереженого користувача.</returns>
	public abstract Task<UserId> SaveAsync(
		UserData data,
		UserId? id = null,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Видаляє користувача.
	/// </summary>
	public abstract Task DeleteAsync(
		UserId id,
		CancellationToken cancellationToken = default);
}
