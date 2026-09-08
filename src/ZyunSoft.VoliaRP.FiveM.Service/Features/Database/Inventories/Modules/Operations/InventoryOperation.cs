using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations;

/// <summary>
/// Агрегат операції над предметами.
/// </summary>
public sealed class InventoryOperation
{
	internal InventoryOperation(InventoryOperationId id, InventoryOperationData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		Id = id;
		Data = data;
	}

	/// <summary>
	/// Ідентифікатор операції.
	/// </summary>
	public InventoryOperationId Id { get; }

	/// <summary>
	/// Дані операції.
	/// </summary>
	public InventoryOperationData Data { get; }

}
