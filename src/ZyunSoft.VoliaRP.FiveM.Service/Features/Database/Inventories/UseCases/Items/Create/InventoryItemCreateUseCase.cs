using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

/// <summary>
/// Створює новий екземпляр предмета та записує операцію його створення.
/// </summary>
public sealed class InventoryItemCreateUseCase : InventoryItemUseCase
{
	private readonly InventoryItemRepository inventoryItemRepository;
	private readonly InventoryItemDefinitionStore inventoryItemDefinitionStore;
	private readonly InventoryRepository inventoryRepository;
	private readonly IUnitOfWork unitOfWork;

	internal InventoryItemCreateUseCase(
		InventoryItemRepository inventoryItemRepository,
		InventoryItemDefinitionStore inventoryItemDefinitionStore,
		InventoryRepository inventoryRepository,
		IUnitOfWork unitOfWork,
		InventoryOperationRepository inventoryOperationRepository)
		: base(inventoryOperationRepository)
	{
		this.inventoryItemRepository = inventoryItemRepository;
		this.inventoryItemDefinitionStore = inventoryItemDefinitionStore;
		this.inventoryRepository = inventoryRepository;
		this.unitOfWork = unitOfWork;
	}

	public Task<InventoryOperationResult<InventoryItem>> ExecuteAsync(
		InventoryItemCreateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => CreateAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<InventoryItem>> CreateAsync(
		InventoryItemCreateParameters parameters,
		CancellationToken cancellationToken)
	{
		InventoryOperation operation = InventoryOperation.Create(
			InventoryOperationType.Creation,
			parameters.OperationContext);

		OperationId operationId = await SaveOperationHistoryAsync(
			operation,
			cancellationToken);

		InventoryItemDefinition definition = await inventoryItemDefinitionStore.GetByCodeAsync(
			parameters.DefinitionCode,
			cancellationToken);
		InventoryItem item = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				definition,
				parameters.Quantity,
				operation),
			cancellationToken: cancellationToken);

		_ = await inventoryRepository.SaveAsync(
			parameters.Inventory.PlaceItem(item),
			cancellationToken);

		InventoryOperationEntry entry = operation.CreateEntry(
			item,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Creation);
		operation.AddEntry(entry);

		await AppendOperationEntryHistoryAsync(
			entry,
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(item, operationId);
	}
}
