using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Звичайний предмет, який займає спеціальний слот і підвищує місткість рюкзака.</summary>
public sealed class BackpackExpansionItem : InventoryItem
{
	private readonly BackpackExpansionItemDefinition definition;

	/// <summary>Створює предмет розширення за його визначенням.</summary>
	public BackpackExpansionItem(BackpackExpansionItemDefinition definition)
		: this(Guid.NewGuid(), definition)
	{
	}

	/// <summary>Відновлює предмет розширення зі сховища.</summary>
	internal BackpackExpansionItem(Guid id, BackpackExpansionItemDefinition definition)
		: base(id, (definition ?? throw new ArgumentNullException(nameof(definition))).InventoryTemplate)
	{
		this.definition = definition;
	}

	/// <summary>Код предмета, за яким FiveM знаходить ігрові параметри.</summary>
	public CatalogCode Code => definition.Code;

	/// <summary>Місткість, яку рюкзак має мати до встановлення предмета.</summary>
	public int RequiredSlotCount => definition.RequiredSlotCount;

	/// <summary>Місткість, яку предмет відкриває.</summary>
	public int ResultingSlotCount => definition.ResultingSlotCount;

	/// <summary>Ціна придбання цього рівня розширення.</summary>
	public decimal Price => definition.Price;

	/// <inheritdoc />
	protected override InventoryWeight CalculateWeight(int quantity)
	{
		return definition.InventoryTemplate.Weight * quantity;
	}
}
