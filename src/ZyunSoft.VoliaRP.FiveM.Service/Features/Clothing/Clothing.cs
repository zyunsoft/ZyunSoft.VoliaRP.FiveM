using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;

/// <summary>
/// Предмет одягу, який займає унікальний типізований слот аутфіта.
/// </summary>
public sealed class Clothing : InventoryItem
{
	private readonly InventoryItemTemplate template;

	/// <summary>Створює новий предмет одягу за його визначенням.</summary>
	public Clothing(ClothingDefinition definition)
		: this(Guid.NewGuid(), definition)
	{
	}

	/// <summary>Відновлює предмет одягу зі збереженим визначенням і кількістю.</summary>
	internal Clothing(Guid id, ClothingDefinition definition, int quantity = 1)
		: base(
			id,
			(definition ?? throw new ArgumentNullException(nameof(definition))).InventoryTemplate,
			quantity)
	{
		Type = definition.Type;
		Gender = definition.Gender;
		template = definition.InventoryTemplate;
	}

	/// <summary>Тип одягу та слот, у якому його можна розмістити.</summary>
	public ClothingType Type { get; }

	/// <summary>Стать, для якої призначений предмет.</summary>
	public ClothingGender Gender { get; }

	/// <summary>Глобально унікальний код шаблону з каталогу FiveM.</summary>
	public CatalogCode Code => template.Code;

	/// <inheritdoc />
	protected override InventoryWeight CalculateWeight(int quantity)
	{
		return template.Weight * quantity;
	}
}
