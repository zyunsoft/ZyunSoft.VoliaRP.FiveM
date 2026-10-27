using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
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
		Guid id,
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

	/// <summary>Атомарно оновлює один параметр налаштувань облікового запису.</summary>
	Task<Dictionary<string, JsonElement>?> UpdateSettingAsync(
		Guid userId,
		SettingName settingName,
		string valueJson,
		DateTimeOffset now,
		string? expectedValueJson = null,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає змінене дерево інвентаря користувача та запис операції.</summary>
	Task SaveInventoryAsync(
		User user,
		IReadOnlyCollection<Inventory> changedInventories,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Видаляє користувача.
	/// </summary>
	Task DeleteAsync(
		Guid id,
		CancellationToken cancellationToken = default);
}
