using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;

/// <summary>
/// Репозиторій typed-даних персонажа.
/// </summary>
public abstract class CharacterRepository
{
	public abstract Task<Character> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<Character> SaveAsync(
		Character character,
		CancellationToken cancellationToken = default);
}
