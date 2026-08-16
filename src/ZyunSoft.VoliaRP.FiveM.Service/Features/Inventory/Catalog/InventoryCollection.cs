namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

/// <summary>Іменована незмінна колекція визначень предметів для однієї механіки.</summary>
public sealed class InventoryCollection
{
	private readonly IReadOnlyDictionary<InventoryItemId, InventoryItemDefinition> definitions;

	public InventoryCollection(IEnumerable<InventoryItemDefinition> items)
	{
		ArgumentNullException.ThrowIfNull(items);
		Dictionary<InventoryItemId, InventoryItemDefinition> index = [];
		foreach (InventoryItemDefinition item in items)
		{
			if (!index.TryAdd(item.Id, item))
			{
				throw new InvalidOperationException($"Предмет каталогу '{item.Id.Value}' визначено повторно.");
			}
		}
		definitions = index;
	}

	public IEnumerable<InventoryItemDefinition> Items => definitions.Values;

	public bool Contains(InventoryItemId id)
	{
		return definitions.ContainsKey(id);
	}

	public bool TryGet(InventoryItemId id, out InventoryItemDefinition? item)
	{
		return definitions.TryGetValue(id, out item);
	}
}
