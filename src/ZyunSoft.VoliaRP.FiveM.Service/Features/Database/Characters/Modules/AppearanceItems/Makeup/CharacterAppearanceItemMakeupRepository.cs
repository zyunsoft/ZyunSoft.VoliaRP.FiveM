using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup;

/// <summary>
/// Репозиторій typed-даних makeup-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemMakeupRepository
{
	public abstract Task<CharacterAppearanceItemMakeup?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemMakeup> SaveAsync(
		CharacterAppearanceItemMakeup appearance,
		CancellationToken cancellationToken = default);
}
