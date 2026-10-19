using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;

/// <summary>Поєднує спільні правила предмета з його типом у фічі одягу.</summary>
public class ClothingDefinition
{
	/// <summary>Створює визначення предмета одягу.</summary>
	public ClothingDefinition(
		InventoryItemTemplate inventoryTemplate,
		ClothingType type,
		ClothingGender gender)
	{
		ArgumentNullException.ThrowIfNull(inventoryTemplate);
		if (!Enum.IsDefined(type))
		{
			throw new ClothingTypeInvalidException();
		}
		InventoryTemplate = inventoryTemplate;
		Type = type;
		Gender = gender;
	}

	/// <summary>Спільні правила ваги та стакання.</summary>
	public InventoryItemTemplate InventoryTemplate { get; }

	/// <summary>Тип одягу та слот аутфіта.</summary>
	public ClothingType Type { get; }

	/// <summary>Стать, для якої призначений предмет.</summary>
	public ClothingGender Gender { get; }
}
