using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Operations.Create;

/// <summary>Створює інвентар, визначений конкретною фічею.</summary>
public sealed class InventoryCreateOperation(IInventoryRepository inventoryRepository)
{
	/// <summary>Зберігає інвентар і журналює його створення.</summary>
	public Task ExecuteAsync(
		Inventory inventory,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		context.EnsureValid();
		return inventoryRepository.CreateAsync(inventory, context, cancellationToken);
	}
}
