using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>
/// Репозиторій typed-даних персонажа.
/// </summary>
public abstract class CharacterRepository
{
	public abstract Task<Character> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Завантажує персонажа з блокуванням рядка до завершення поточної транзакції.
	/// </summary>
	public abstract Task<Character> GetForUpdateAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<Character> SaveAsync(
		Character character,
		CancellationToken cancellationToken = default);
}
