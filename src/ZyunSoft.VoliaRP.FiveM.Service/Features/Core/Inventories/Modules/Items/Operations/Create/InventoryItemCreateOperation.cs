using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

/// <summary>
/// Перевіряє правила інвентаря та створює предмет у ньому.
/// </summary>
public sealed class InventoryItemCreateOperation(
	IInventoryItemRepository inventoryItemRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Створює предмет і розміщує його у вказаному інвентарі.
	/// </summary>
	/// <param name="itemType">Тип предмета.</param>
	/// <param name="ownWeight">Власна вага предмета без вмісту його контейнерів.</param>
	/// <param name="destination">Інвентар, який перевіряє власні правила розміщення.</param>
	/// <param name="slot">Слот або <see langword="null"/> для інвентаря без слотів.</param>
	/// <param name="context">Джерело та актор операції.</param>
	/// <param name="cancellationToken">Токен скасування.</param>
	/// <returns>Ідентифікатор створеного предмета.</returns>
	public Task<InventoryItemId> ExecuteAsync(
		InventoryItemType itemType,
		InventoryWeight ownWeight,
		Inventory destination,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(destination);
		context.EnsureValid();

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			if (!destination.HasLoadedItems)
			{
				await inventoryItemRepository.LoadItemsAsync(destination, transactionCancellationToken);
			}
			destination.EnsureCanPlace(itemType, slot);
			InventoryItemPlacement item = await inventoryItemRepository.CreateAsync(
				itemType,
				ownWeight,
				destination,
				slot,
				context,
				transactionCancellationToken);
			destination.AddItem(item);
			return item.ItemId;
		}, cancellationToken);
	}
}
