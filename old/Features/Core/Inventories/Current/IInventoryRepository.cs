using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>Зберігає базові властивості інвентаря.</summary>
public interface IInventoryRepository
{
	/// <summary>Створює інвентар і записує створення до журналу операцій.</summary>
	Task CreateAsync(
		Inventory inventory,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default);
}
