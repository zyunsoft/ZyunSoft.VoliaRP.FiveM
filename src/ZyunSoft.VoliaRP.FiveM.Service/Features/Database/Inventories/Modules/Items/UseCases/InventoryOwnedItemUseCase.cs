using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.EnsureOwnership;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.UseCases;

/// <summary>
/// Спільна інфраструктура use case-ів, які можуть перевіряти власність предмета.
/// </summary>
public abstract class InventoryOwnedItemUseCase(
	InventoryOperationRepository inventoryOperationRepository,
	InventoryItemEnsureOwnershipCommand inventoryItemEnsureOwnershipCommand)
	: InventoryItemUseCase(inventoryOperationRepository)
{
	/// <summary>
	/// Перевіряє власність предмета, якщо цього вимагає сценарій.
	/// </summary>
	protected Task EnsureItemOwnershipAsync(
		ItemInstanceId itemInstanceId,
		InventoryId inventoryId,
		bool checkOwnership,
		CancellationToken cancellationToken)
	{
		return checkOwnership
			? inventoryItemEnsureOwnershipCommand.ExecuteAsync(
				itemInstanceId,
				inventoryId,
				cancellationToken)
			: Task.CompletedTask;
	}
}
