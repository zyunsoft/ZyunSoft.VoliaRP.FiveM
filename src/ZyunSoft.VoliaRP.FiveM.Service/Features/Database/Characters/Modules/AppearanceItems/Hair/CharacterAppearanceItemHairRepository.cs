using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair;

/// <summary>
/// Репозиторій typed-даних hair-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemHairRepository
{
	public abstract Task<CharacterAppearanceItemHair?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemHair> SaveAsync(
		CharacterAppearanceItemHair appearance,
		CancellationToken cancellationToken = default);
}
