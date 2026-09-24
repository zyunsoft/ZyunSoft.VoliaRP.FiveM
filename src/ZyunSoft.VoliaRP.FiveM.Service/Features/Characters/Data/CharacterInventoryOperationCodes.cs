using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Коди операцій інвентаря, ініційованих фічею персонажів.
/// </summary>
public static class CharacterInventoryOperationCodes
{
	public static readonly InventoryOperationActorType ActorType = new(2);

	public static readonly InventoryOperationSourceType CreationSourceType = new(2);
}
