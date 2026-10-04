using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Репозиторій даних персонажів.
/// </summary>
public interface ICharacterRepository
{
	/// <summary>
	/// Знаходить персонажа за власником і позицією.
	/// </summary>
	Task<Character?> FindAsync(
		UserId userId,
		CharacterSlot slot,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Повертає персонажів користувача у порядку слотів.
	/// </summary>
	Task<IReadOnlyList<Character>> GetByUserAsync(
		UserId userId,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Додає персонажа до вільного слота власника.
	/// </summary>
	Task CreateAsync(
		Character character,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає змінений стан персонажа.
	/// </summary>
	Task SaveAsync(
		Character character,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Блокує персонажа до завершення транзакції, що змінює його екіпірування.
	/// </summary>
	Task LockForInventoryOperationAsync(
		UserId userId,
		CharacterSlot slot,
		CancellationToken cancellationToken = default);
}
