using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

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
	/// Знаходить користувача за основним license-ідентифікатором.
	/// </summary>
	public abstract Task<User?> FindByLicenseAsync(
		string license,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить усіх користувачів, яким належить хоча б один доступний ідентифікатор.
	/// </summary>
	public abstract Task<IReadOnlyList<User>> FindByAnyIdentifierAsync(
		string? fivem,
		string license,
		string? discord,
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
	/// Створює користувача або повертає ідентифікатор користувача, створеного паралельним запитом.
	/// </summary>
	public abstract Task<(User User, bool Created)> CreateOrFindAsync(
		UserData data,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Видаляє користувача.
	/// </summary>
	public abstract Task DeleteAsync(
		UserId id,
		CancellationToken cancellationToken = default);
}
