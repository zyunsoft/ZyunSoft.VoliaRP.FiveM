using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick;

/// <summary>
/// Репозиторій typed-даних lipstick-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemLipstickRepository
{
	public abstract Task<CharacterAppearanceItemLipstick?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemLipstick> SaveAsync(
		CharacterAppearanceItemLipstick appearance,
		CancellationToken cancellationToken = default);
}
