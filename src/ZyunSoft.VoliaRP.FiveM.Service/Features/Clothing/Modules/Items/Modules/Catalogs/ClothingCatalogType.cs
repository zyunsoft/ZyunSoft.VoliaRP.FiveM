using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;

/// <summary>
/// Визначає тип предмета одягу та його відповідність компоненту GTA.
/// </summary>
public abstract record ClothingCatalogType
{
	/// <summary>
	/// Створює визначення категорії одягу.
	/// </summary>
	protected ClothingCatalogType(
		short value,
		InventoryItemType itemType,
		bool isProp,
		ClothingCatalogComponentIndex componentIndex)
	{
		if (value <= 0
			|| itemType.Value <= 0
			|| componentIndex.Value < 0
			|| (isProp ? componentIndex.Value > 7 : componentIndex.Value > 11))
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Value = value;
		ItemType = itemType;
		IsProp = isProp;
		ComponentIndex = componentIndex;
	}

	/// <summary>
	/// Код типу для збереження посилань на каталог.
	/// </summary>
	public short Value { get; }

	/// <summary>
	/// Тип предмета одягу в ядрі інвентаря.
	/// </summary>
	public InventoryItemType ItemType { get; }

	/// <summary>
	/// Визначає, чи тип одягу застосовується як GTA prop.
	/// </summary>
	public bool IsProp { get; }

	/// <summary>
	/// Індекс GTA-компонента або prop.
	/// </summary>
	public ClothingCatalogComponentIndex ComponentIndex { get; }
}
