using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo;

/// <summary>
/// Репозиторій typed-даних tattoo-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemTattooRepository
{
	public abstract Task<CharacterAppearanceItemTattoo?> FindByItemInstanceIdAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default);

	public abstract Task<CharacterAppearanceItemTattoo> SaveAsync(
		CharacterAppearanceItemTattoo appearance,
		CancellationToken cancellationToken = default);
}
