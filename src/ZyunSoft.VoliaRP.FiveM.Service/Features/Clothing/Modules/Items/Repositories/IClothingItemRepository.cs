using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Repositories;

/// <summary>Зберігає посилання предметів одягу на каталоги та їхні варіації.</summary>
public interface IClothingItemRepository
{
	/// <summary>Повертає дані одягу для вказаних предметів.</summary>
	Task<IReadOnlyList<ClothingItem>> FindByIdsAsync(
		IReadOnlyCollection<InventoryItemId> itemIds,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає прив’язку предмета до каталогу одягу.</summary>
	Task SaveAsync(
		ClothingItem item,
		CancellationToken cancellationToken = default);
}
