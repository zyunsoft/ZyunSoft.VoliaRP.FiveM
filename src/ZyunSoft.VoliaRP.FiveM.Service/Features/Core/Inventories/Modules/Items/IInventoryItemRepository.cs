using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;

/// <summary>
/// Зберігає ідентичність предмета, його розміщення та історію операції.
/// </summary>
public interface IInventoryItemRepository
{
	/// <summary>
	/// Знаходить поточне розміщення предмета та блокує його до завершення транзакції.
	/// </summary>
	Task<InventoryItemPlacement?> FindPlacementAsync(
		InventoryItemId itemId,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Повертає предмети, розміщені у вказаному інвентарі.
	/// </summary>
	Task LoadItemsAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Створює предмет і розміщує його в інвентарі як одну залоговану операцію.
	/// </summary>
	/// <param name="itemType">Тип предмета.</param>
	/// <param name="address">Адреса інвентаря.</param>
	/// <param name="slot">Слот або <see langword="null"/> для інвентаря без слотів.</param>
	/// <param name="context">Джерело та актор операції.</param>
	/// <param name="cancellationToken">Токен скасування.</param>
	/// <returns>Ідентифікатор створеного предмета.</returns>
	Task<InventoryItemPlacement> CreateAsync(
		InventoryItemType itemType,
		InventoryWeight ownWeight,
		Inventory inventory,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Переміщує наявний предмет у вказаний інвентар та журналює зміну розміщення.
	/// </summary>
	Task MoveAsync(
		InventoryItemId itemId,
		Inventory source,
		Inventory destination,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Міняє місцями два предмети в різних слотах одного інвентаря та записує обидва переміщення однією операцією.
	/// </summary>
	Task SwapAsync(
		InventoryItemId firstItemId,
		InventoryItemId secondItemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default);
}
