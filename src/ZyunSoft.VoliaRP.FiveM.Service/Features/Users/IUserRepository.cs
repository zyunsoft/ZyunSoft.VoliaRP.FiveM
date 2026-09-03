using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Репозиторій агрегатів користувачів.
/// </summary>
public interface IUserRepository
{
	/// <summary>
	/// Знаходить користувача за внутрішнім ідентифікатором.
	/// </summary>
	/// <param name="id">Внутрішній ідентифікатор користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Користувач або <see langword="null"/>.</returns>
	Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить користувача за повною комбінацією зовнішніх ідентифікаторів.
	/// </summary>
	/// <param name="identifiers">Зовнішні ідентифікатори користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Користувач або <see langword="null"/>.</returns>
	Task<User?> FindByIdentifiersAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить користувача, якому належить хоча б один ідентифікатор.
	/// </summary>
	/// <param name="identifiers">Зовнішні ідентифікатори користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Користувач або <see langword="null"/>.</returns>
	Task<User?> FindByAnyIdentifierAsync(
		UserIdentifiers identifiers,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає дані користувача.
	/// </summary>
	/// <param name="data">Дані користувача.</param>
	/// <param name="id">Ідентифікатор існуючого користувача або <see langword="null"/> для нового.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Ідентифікатор збереженого користувача.</returns>
	Task<UserId> SaveAsync(
		UserData data,
		UserId? id = null,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Видаляє користувача.
	/// </summary>
	/// <param name="id">Ідентифікатор користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	Task DeleteAsync(
		UserId id,
		CancellationToken cancellationToken = default);
}
