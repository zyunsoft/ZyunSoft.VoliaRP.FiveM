using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Appearance;

/// <summary>Предмет зовнішності з незалежним від FiveM ID та його поточним runtime-відображенням.</summary>
public sealed record AppearanceInventoryItem(
	InventoryItemDefinition Definition,
	CharacterModelGender? Gender,
	int RuntimeValue);

public sealed class AppearanceInventoryCollection
{
	private readonly IReadOnlyDictionary<int, AppearanceInventoryItem> byRuntimeValue;

	public AppearanceInventoryCollection(IEnumerable<AppearanceInventoryItem> items)
	{
		var index = new Dictionary<int, AppearanceInventoryItem>();
		foreach (AppearanceInventoryItem item in items)
		{
			if (!index.TryAdd(item.RuntimeValue, item))
			{
				throw new InvalidOperationException($"Runtime-значення '{item.RuntimeValue}' визначено повторно.");
			}
		}

		Items = new InventoryCollection(index.Values.Select(item => item.Definition));
		byRuntimeValue = index;
	}

	public InventoryCollection Items { get; }

	public bool ContainsRuntimeValue(int value) => byRuntimeValue.ContainsKey(value);
}
