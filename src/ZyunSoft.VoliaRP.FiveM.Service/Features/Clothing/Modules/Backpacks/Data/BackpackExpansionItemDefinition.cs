using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;

/// <summary>Визначення звичайного предмета, що розширює місткість рюкзака на один рівень.</summary>
public sealed class BackpackExpansionItemDefinition
{
	/// <summary>Створює визначення переходу місткості.</summary>
	public BackpackExpansionItemDefinition(
		InventoryItemTemplate inventoryTemplate,
		int requiredSlotCount,
		int resultingSlotCount,
		decimal price)
	{
		ArgumentNullException.ThrowIfNull(inventoryTemplate);
		if (inventoryTemplate.MaximumStackSize != 1
			|| !Backpack.SupportsUpgrade(requiredSlotCount, resultingSlotCount)
			|| price < 0)
		{
			throw new BackpackExpansionDefinitionInvalidException();
		}

		InventoryTemplate = inventoryTemplate;
		RequiredSlotCount = requiredSlotCount;
		ResultingSlotCount = resultingSlotCount;
		Price = price;
	}

	/// <summary>Код предмета у каталозі сервісу та Lua-ресурсу.</summary>
	public CatalogCode Code => InventoryTemplate.Code;

	/// <summary>Спільний шаблон ваги предмета.</summary>
	public InventoryItemTemplate InventoryTemplate { get; }

	/// <summary>Місткість, яка має бути активною перед встановленням предмета.</summary>
	public int RequiredSlotCount { get; }

	/// <summary>Місткість після встановлення предмета.</summary>
	public int ResultingSlotCount { get; }

	/// <summary>Ціна придбання цього рівня розширення.</summary>
	public decimal Price { get; }
}
