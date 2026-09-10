using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow;

/// <summary>
/// Репозиторій typed-даних eyebrow-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemEyebrowRepository
{
	public abstract Task<CharacterAppearanceItemEyebrow?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemEyebrow> SaveAsync(
		CharacterAppearanceItemEyebrow appearance,
		CancellationToken cancellationToken = default);
}
