using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;

/// <summary>
/// Зберігає специфічні параметри предметів зовнішності.
/// </summary>
public interface ICharacterAppearanceItemRepository
{
	/// <summary>
	/// Знаходить дані предметів за їхніми ідентифікаторами.
	/// </summary>
	Task<IReadOnlyList<CharacterAppearanceItem>> FindByIdsAsync(
		IReadOnlyCollection<InventoryItemId> itemIds,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає специфічні дані предмета зовнішності.
	/// </summary>
	Task SaveAsync(
		CharacterAppearanceItem item,
		CancellationToken cancellationToken = default);
}
