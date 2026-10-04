using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create;

/// <summary>
/// Параметри створення персонажа в основному інвентарі користувача.
/// </summary>
public sealed record CharacterCreateParameters(
	UserPrimaryInventory Inventory,
	InventoryOperationContext OperationContext);
