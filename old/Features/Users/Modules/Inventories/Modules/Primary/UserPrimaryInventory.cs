using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary;

/// <summary>
/// Основний інвентар користувача.
/// </summary>
public sealed class UserPrimaryInventory : UserInventory
{
	/// <summary>
	/// Тип основного інвентаря користувача.
	/// </summary>
	public static readonly InventoryType Type = new(InventoryCodeValues.User.Inventories.Primary);

	public static InventoryId IdFor(UserId userId)
	{
		ArgumentNullException.ThrowIfNull(userId);
		return new InventoryId(
			OwnerType,
			userId.Value,
			Type);
	}

	internal UserPrimaryInventory(InventoryId id, InventoryData data) : base(id, data)
	{
		if (id.Type != Type)
		{
			throw new UserPrimaryInventoryTypeMismatchException();
		}
	}

	protected override Inventory WithData(InventoryData data)
	{
		return new UserPrimaryInventory(Id, data);
	}
}
