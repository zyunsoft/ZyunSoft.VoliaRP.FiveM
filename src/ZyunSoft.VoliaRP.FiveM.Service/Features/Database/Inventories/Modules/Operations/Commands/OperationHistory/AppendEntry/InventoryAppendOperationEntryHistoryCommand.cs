using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data.Entries;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Commands.OperationHistory.AppendEntry;

/// <summary>
/// Додає запис до історії операцій інвентаря, якщо для сценарію увімкнено історію.
/// </summary>
public sealed class InventoryAppendOperationEntryHistoryCommand(
	InventoryOperationRepository inventoryOperationRepository)
{
	public Task ExecuteAsync(
		InventoryOperationEntry entry,
		InventoryOperationHistoryMode historyMode,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(entry);

		return historyMode == InventoryOperationHistoryMode.Required
			? inventoryOperationRepository.AppendEntryAsync(entry, cancellationToken)
			: Task.CompletedTask;
	}
}
