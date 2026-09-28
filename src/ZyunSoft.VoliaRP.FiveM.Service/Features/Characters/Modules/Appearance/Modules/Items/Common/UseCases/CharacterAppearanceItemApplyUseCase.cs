using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Update;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;

/// <summary>
/// Спільний сценарій застосування одного типізованого предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemApplyUseCase<TItem>(
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateOperation inventoryUpdateItemUseCase,
	CharacterAppearanceItemHistoryRepository appearanceItemHistoryRepository,
	Func<ItemInstanceId, CancellationToken, Task<TItem>> getTypedItemAsync,
	IUnitOfWork unitOfWork)
	where TItem : CharacterAppearanceItem
{
	protected abstract InventoryItemType ItemType { get; }

	protected abstract TItem BindToInventoryItem(
		TItem item,
		InventoryItem inventoryItem);

	protected abstract Task<TItem> SaveTypedItemAsync(
		TItem item,
		CancellationToken cancellationToken);

	public Task<TItem> ExecuteAsync(
		TItem item,
		CharacterAppearanceItemApplyParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => ExecuteInTransactionAsync(
				item,
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<TItem> ExecuteInTransactionAsync(
		TItem item,
		CharacterAppearanceItemApplyParameters parameters,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceInventory inventory = await appearanceInventoryResolver.ResolveAsync(
			parameters.CharacterId,
			createIfMissing: false,
			cancellationToken);
		InventoryItem existingItem = (await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			ItemType,
			includeRemoved: false,
			cancellationToken: cancellationToken)).SingleOrDefault()
			?? throw new InventoryItemNotFoundException();

		TItem previousTypedItem = await getTypedItemAsync(
			existingItem.Id,
			cancellationToken);
		InventoryOperationResult<InventoryItem> updateResult = await inventoryUpdateItemUseCase.ExecuteAsync(
			new InventoryItemUpdateParameters(
				inventory.Id,
				existingItem.Id,
				parameters.OperationContext),
			cancellationToken);
		TItem boundItem = BindToInventoryItem(item, updateResult.Value);
		TItem savedItem = await SaveTypedItemAsync(boundItem, cancellationToken);
		await appearanceItemHistoryRepository.AppendAsync(
			updateResult.OperationId ?? throw new InvalidOperationException("Операція оновлення не повернула ідентифікатор."),
			previousTypedItem,
			savedItem,
			cancellationToken);

		return savedItem;
	}
}
