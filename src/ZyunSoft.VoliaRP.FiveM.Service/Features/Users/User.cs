using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Агрегат користувача FiveM.
/// </summary>
public sealed class User : IInventoryOwner
{
	public InventoryOwnerType InventoryOwnerType => UserInventory.OwnerType;

	public long InventoryOwnerId => Id.Value;

	/// <summary>
	/// Внутрішній ідентифікатор користувача.
	/// </summary>
	public UserId Id { get; }

	/// <summary>
	/// Дані користувача.
	/// </summary>
	public UserData Data { get; }

	internal User(UserId id, UserData data)
	{
		ArgumentNullException.ThrowIfNull(id);
		ArgumentNullException.ThrowIfNull(data);

		Id = id;
		Data = data;
	}
}
