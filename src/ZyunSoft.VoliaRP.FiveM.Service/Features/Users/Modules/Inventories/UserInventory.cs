using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories;

/// <summary>
/// Базовий інвентар, власником якого є користувач.
/// </summary>
public abstract class UserInventory : Inventory
{
	/// <summary>
	/// Тип власника для всіх інвентарів користувача.
	/// </summary>
	public static readonly InventoryOwnerType OwnerType = new(InventoryCodeValues.User.OwnerType);

	protected UserInventory(InventoryId id, InventoryData data) : base(id, data)
	{
		if (id.OwnerType != OwnerType)
		{
			throw new UserInventoryOwnerMismatchException();
		}
	}

	public UserId UserId => new(Id.OwnerId);
}
