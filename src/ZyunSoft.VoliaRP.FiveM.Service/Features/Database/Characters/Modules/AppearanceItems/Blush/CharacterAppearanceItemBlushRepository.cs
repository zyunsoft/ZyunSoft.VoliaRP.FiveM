using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush;

/// <summary>
/// Репозиторій typed-даних blush-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemBlushRepository
{
	public abstract Task<CharacterAppearanceItemBlush?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemBlush> SaveAsync(
		CharacterAppearanceItemBlush appearance,
		CancellationToken cancellationToken = default);
}
