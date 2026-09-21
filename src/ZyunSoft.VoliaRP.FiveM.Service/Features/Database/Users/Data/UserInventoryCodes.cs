using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

/// <summary>
/// Коди інвентарів і власників, які належать фічі користувачів.
/// </summary>
public static class UserInventoryCodes
{
	public static readonly InventoryOwnerType OwnerType = new(1);

	public static readonly InventoryType PrimaryInventoryType = new(1);
}
