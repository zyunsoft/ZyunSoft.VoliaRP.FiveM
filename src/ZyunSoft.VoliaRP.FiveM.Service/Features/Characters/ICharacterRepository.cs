namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Репозиторій даних персонажів.
/// </summary>
public interface ICharacterRepository
{
	/// <summary>Знаходить персонажа-предмет за його ідентифікатором.</summary>
	Task<Character?> FindByIdAsync(
		Guid id,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Створює записи персонажа та його специфічних даних.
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
}
