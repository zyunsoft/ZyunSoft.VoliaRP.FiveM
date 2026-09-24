using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Update;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.UseCases;

/// <summary>
/// Спільний use case застосування одного typed-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemApplyUseCase<TItem>(
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	where TItem : class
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
		Inventory inventory = await appearanceInventoryResolver.ResolveAsync(
			parameters.CharacterId,
			createIfMissing: false,
			cancellationToken);
		InventoryItem existingItem = (await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			ItemType,
			includeRemoved: false,
			definitionCodes: [],
			cancellationToken: cancellationToken)).SingleOrDefault()
			?? throw new InventoryItemNotFoundException();

		InventoryItem itemToSave = (await inventoryUpdateItemUseCase.ExecuteAsync(
			new InventoryItemUpdateParameters(
				existingItem,
				parameters.OperationContext,
				parameters.SaveHistory),
			cancellationToken)).Value;
		TItem boundItem = BindToInventoryItem(item, itemToSave);
		return await SaveTypedItemAsync(boundItem, cancellationToken);
	}
}
