using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Update;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply;

/// <summary>
/// Спільний workflow застосування одного typed-предмета зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemApplyWorkflow<TItem>(
	InventoryItemRepository inventoryItemRepository,
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemCreateUseCase inventoryCreateItemUseCase,
	InventoryItemUpdateUseCase inventoryUpdateItemUseCase,
	IUnitOfWork unitOfWork)
	where TItem : class
{
	protected abstract InventoryItemType ItemType { get; }

	protected abstract string DefinitionCode { get; }

	protected abstract TItem BindToInventoryItem(
		TItem item,
		InventoryItem inventoryItem);

	protected abstract Task<TItem> SaveTypedItemAsync(
		TItem item,
		CancellationToken cancellationToken);

	public Task<TItem> ExecuteAsync(
		InventoryId inventoryId,
		TItem item,
		CharacterAppearanceItemApplyParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => ExecuteInTransactionAsync(
				inventoryId,
				item,
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<TItem> ExecuteInTransactionAsync(
		InventoryId inventoryId,
		TItem item,
		CharacterAppearanceItemApplyParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory inventory = await inventoryResolveCommand.ExecuteAsync(
			inventoryId,
			createIfMissing: true,
			cancellationToken);
		InventoryItem? existingItem = (await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			ItemType,
			includeRemoved: false,
			definitionCodes: [],
			cancellationToken: cancellationToken)).SingleOrDefault();

		InventoryItem itemToSave = existingItem is null
			? (await inventoryCreateItemUseCase.ExecuteAsync(
				new InventoryItemCreateParameters(
					inventory,
					DefinitionCode,
					1,
					parameters.SourceType,
					parameters.SourceId,
					parameters.ActorType,
					parameters.ActorId),
				cancellationToken)).Value
			: (await inventoryUpdateItemUseCase.ExecuteAsync(
				new InventoryItemUpdateParameters(
					existingItem,
					parameters.SourceType,
					parameters.SourceId,
					parameters.ActorType,
					parameters.ActorId,
					parameters.SaveHistory),
				cancellationToken)).Value;
		TItem boundItem = BindToInventoryItem(item, itemToSave);
		return await SaveTypedItemAsync(boundItem, cancellationToken);
	}
}
