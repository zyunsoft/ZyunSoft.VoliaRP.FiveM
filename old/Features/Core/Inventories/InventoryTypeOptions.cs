using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Пов'язує збережені типи інвентарів із доменними типами фіч.
/// </summary>
public sealed class InventoryTypeOptions
{
	private readonly Dictionary<(short OwnerType, short Type), Func<InventoryId, InventoryData, Inventory>> factories = [];

	public void Register(
		InventoryOwnerType ownerType,
		InventoryType type,
		Func<InventoryId, InventoryData, Inventory> factory)
	{
		ArgumentNullException.ThrowIfNull(factory);

		if (!factories.TryAdd((ownerType.Value, type.Value), factory))
		{
			throw new InvalidOperationException($"Inventory type {ownerType.Value}:{type.Value} is already registered.");
		}
	}

	internal Inventory Create(InventoryId id, InventoryData data)
	{
		return factories.TryGetValue((id.OwnerType.Value, id.Type.Value), out Func<InventoryId, InventoryData, Inventory>? factory)
			? factory(id, data)
			: throw new InvalidOperationException($"Inventory type {id.OwnerType.Value}:{id.Type.Value} is not registered.");
	}
}
