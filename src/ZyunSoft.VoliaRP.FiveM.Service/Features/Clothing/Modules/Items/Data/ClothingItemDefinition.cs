using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Data;

/// <summary>Поєднує спільні правила предмета з його типом у фічі одягу.</summary>
public sealed class ClothingItemDefinition
{
	/// <summary>Створює визначення предмета одягу.</summary>
	public ClothingItemDefinition(InventoryItemTemplate inventoryTemplate, ClothingType type)
	{
		ArgumentNullException.ThrowIfNull(inventoryTemplate);
		if (!Enum.IsDefined(type))
		{
			throw new ClothingTypeInvalidException();
		}

		InventoryTemplate = inventoryTemplate;
		Type = type;
	}

	/// <summary>Спільні правила ваги та стакання.</summary>
	public InventoryItemTemplate InventoryTemplate { get; }

	/// <summary>Тип одягу та слот аутфіта.</summary>
	public ClothingType Type { get; }
}
