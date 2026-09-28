using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

/// <summary>
/// Коди власників, які реалізуються модулем предметів інвентаря.
/// </summary>
public static class InventoryItemOwnerCodes
{
	public static readonly InventoryOwnerType Item = new(InventoryCodeValues.Item.OwnerType);
}
