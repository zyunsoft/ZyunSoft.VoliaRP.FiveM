using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Конкретний екземпляр предмета.
/// </summary>
public sealed class InventoryItem
{
	internal InventoryItem(InventoryItemInstanceId id, InventoryItemData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		Id = id;
		Data = data;
	}

	/// <summary>
	/// Ідентифікатор екземпляра предмета.
	/// </summary>
	public InventoryItemInstanceId Id { get; }

	/// <summary>
	/// Дані екземпляра предмета.
	/// </summary>
	public InventoryItemData Data { get; }

}
