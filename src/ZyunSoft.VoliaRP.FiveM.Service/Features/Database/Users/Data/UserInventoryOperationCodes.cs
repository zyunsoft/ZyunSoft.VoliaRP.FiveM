using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

/// <summary>
/// Коди операцій інвентаря, ініційованих фічею користувачів.
/// </summary>
public static class UserInventoryOperationCodes
{
	public static readonly InventoryOperationActorType ActorType = new(1);

	public static readonly InventoryOperationSourceType RegistrationSourceType = new(1);
}
