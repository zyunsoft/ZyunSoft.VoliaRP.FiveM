using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Репозиторій агрегатів користувачів.
/// </summary>
public interface IUserRepository
{
	/// <summary>
	/// Знаходить користувача за внутрішнім ідентифікатором.
	/// </summary>
	Task<User?> FindByIdAsync(
		UserId id,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить користувача за основним license-ідентифікатором.
	/// </summary>
	Task<User?> FindByLicenseAsync(
		string license,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Знаходить усіх користувачів, яким належить хоча б один доступний ідентифікатор.
	/// </summary>
	Task<IReadOnlyList<User>> FindByAnyIdentifierAsync(
		string? fivem,
		string license,
		string? discord,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Створює нового користувача.
	/// </summary>
	/// <param name="data">Дані користувача.</param>
	/// <param name="cancellationToken">Токен скасування операції.</param>
	/// <returns>Створений агрегат користувача.</returns>
	Task<User> CreateAsync(
		UserData data,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає зміни агрегата користувача.
	/// </summary>
	Task SaveAsync(
		User user,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Видаляє користувача.
	/// </summary>
	Task DeleteAsync(
		UserId id,
		CancellationToken cancellationToken = default);
}
