using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Ідентичність сутності, якій можуть належати інвентарі.
/// </summary>
public interface IInventoryOwner
{
	InventoryOwnerType InventoryOwnerType { get; }

	long InventoryOwnerId { get; }
}
