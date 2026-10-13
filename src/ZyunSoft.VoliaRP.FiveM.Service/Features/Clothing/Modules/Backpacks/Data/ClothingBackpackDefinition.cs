using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;

/// <summary>Визначення рюкзака зі спільними правилами предмета одягу та початковим типом.</summary>
public sealed class ClothingBackpackDefinition : ClothingDefinition
{
	/// <summary>Створює визначення рюкзака.</summary>
	public ClothingBackpackDefinition(
		InventoryItemTemplate inventoryTemplate,
		ClothingBackpackType defaultType)
		: base(inventoryTemplate, ClothingType.Backpack)
	{
		if (!Enum.IsDefined(defaultType))
		{
			throw new ClothingBackpackDefinitionInvalidException();
		}

		DefaultType = defaultType;
	}

	/// <summary>Початковий тип рюкзака для коду предмета.</summary>
	public ClothingBackpackType DefaultType { get; }
}
