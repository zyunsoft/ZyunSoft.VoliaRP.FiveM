using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;

/// <summary>Визначення рюкзака: код каталогу, власна вага та початкова місткість.</summary>
public sealed class BackpackDefinition
{
	/// <summary>Створює визначення рюкзака.</summary>
	public BackpackDefinition(InventoryItemTemplate inventoryTemplate, int initialSlotCount)
	{
		ArgumentNullException.ThrowIfNull(inventoryTemplate);
		if (!Backpack.SupportsCapacity(initialSlotCount) || inventoryTemplate.MaximumStackSize != 1)
		{
			throw new BackpackDefinitionInvalidException();
		}

		InventoryTemplate = inventoryTemplate;
		InitialSlotCount = initialSlotCount;
	}

	/// <summary>Код предмета у каталозі сервісу та Lua-ресурсу.</summary>
	public CatalogCode Code => InventoryTemplate.Code;

	/// <summary>Спільний шаблон власної ваги предмета.</summary>
	public InventoryItemTemplate InventoryTemplate { get; }

	/// <summary>Початкова місткість без встановленого розширення.</summary>
	public int InitialSlotCount { get; }
}
