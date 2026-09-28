using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

/// <summary>
/// Створює новий екземпляр предмета та записує операцію його створення.
/// </summary>
public sealed class InventoryItemCreateOperation : InventoryItemOperation
{
	private readonly InventoryItemRepository inventoryItemRepository;
	private readonly InventoryItemDefinitionRepository inventoryItemDefinitionRepository;
	private readonly InventoryRepository inventoryRepository;
	private readonly InventoryResolver inventoryResolver;
	private readonly IUnitOfWork unitOfWork;

	internal InventoryItemCreateOperation(
		InventoryItemRepository inventoryItemRepository,
		InventoryItemDefinitionRepository inventoryItemDefinitionRepository,
		InventoryRepository inventoryRepository,
		InventoryResolver inventoryResolver,
		IUnitOfWork unitOfWork,
		InventoryOperationRepository inventoryOperationRepository)
		: base(inventoryOperationRepository)
	{
		this.inventoryItemRepository = inventoryItemRepository;
		this.inventoryItemDefinitionRepository = inventoryItemDefinitionRepository;
		this.inventoryRepository = inventoryRepository;
		this.inventoryResolver = inventoryResolver;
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

		InventoryItemDefinition definition = await inventoryItemDefinitionRepository.GetAsync(
			parameters.DefinitionId,
			cancellationToken);
		InventoryItem item = await inventoryItemRepository.SaveAsync(
			InventoryItemData.CreateFromOperation(
				definition,
				parameters.Quantity,
				operation),
			cancellationToken: cancellationToken);

		Inventory inventory = await inventoryResolver.ResolveAsync(
			parameters.InventoryId,
			createIfMissing: false,
			cancellationToken);
		_ = await inventoryRepository.SaveAsync(
			inventory.PlaceItem(item),
			cancellationToken);

		InventoryOperationEntry entry = operation.CreateEntry(
			item,
			inventory.Id,
			InventoryOperationEntryDirection.Increase,
			InventoryOperationEntryReason.Creation);
		operation.AddEntry(entry);

		await AppendOperationEntryHistoryAsync(
			entry,
			cancellationToken);

		return new InventoryOperationResult<InventoryItem>(item, operationId);
	}
}
