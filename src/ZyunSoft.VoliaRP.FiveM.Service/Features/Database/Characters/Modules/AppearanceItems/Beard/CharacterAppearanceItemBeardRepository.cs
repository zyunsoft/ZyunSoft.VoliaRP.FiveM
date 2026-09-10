using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;

/// <summary>
/// Репозиторій typed-даних beard-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemBeardRepository
{
	public abstract Task<CharacterAppearanceItemBeard?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemBeard> SaveAsync(
		CharacterAppearanceItemBeard appearance,
		CancellationToken cancellationToken = default);
}
