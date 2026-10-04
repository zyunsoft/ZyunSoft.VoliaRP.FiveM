using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories;

/// <summary>
/// Базовий інвентар, власником якого є персонаж-предмет.
/// </summary>
public abstract class CharacterInventory : Inventory
{
	/// <summary>
	/// Тип власника для всіх інвентарів персонажа.
	/// </summary>
	public static readonly InventoryOwnerType OwnerType = new(InventoryCodeValues.Character.OwnerType);

	protected CharacterInventory(InventoryId id, InventoryData data) : base(id, data)
	{
		if (id.OwnerType != OwnerType)
		{
			throw new CharacterInventoryOwnerMismatchException();
		}
	}

	public ItemInstanceId CharacterId => new(Id.OwnerId);
}
