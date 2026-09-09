using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.Save;

/// <summary>
/// Зберігає операцію інвентаря, якщо для сценарію увімкнено історію.
/// </summary>
public sealed class InventorySaveOperationHistoryCommand(
	InventoryOperationRepository inventoryOperationRepository)
{
	public Task ExecuteAsync(
		InventoryOperation operation,
		InventoryOperationHistoryMode historyMode,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(operation);

		return historyMode == InventoryOperationHistoryMode.Required
			? inventoryOperationRepository.SaveAsync(operation, cancellationToken)
			: Task.CompletedTask;
	}
}
