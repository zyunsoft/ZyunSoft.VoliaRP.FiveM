using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Рюкзак є предметом інвентаря з типом, що визначає його місткість.</summary>
public sealed class ClothingBackpack : Inventory
{
	private readonly ClothingBackpackDefinition definition;

	/// <summary>Створює новий порожній рюкзак з початковим типом визначення.</summary>
	public ClothingBackpack(ClothingBackpackDefinition definition)
		: this(Guid.NewGuid(), definition, GetDefaultType(definition))
	{
	}

	/// <summary>Відновлює рюкзак зі сховища.</summary>
	internal ClothingBackpack(
		Guid id,
		ClothingBackpackDefinition definition,
		ClothingBackpackType type,
		long revision = 0)
		: base(id, InventoryOwnerTypeCodes.Item, revision)
	{
		ArgumentNullException.ThrowIfNull(definition);
		if (!Enum.IsDefined(type) || type < definition.DefaultType)
		{
			throw new ClothingBackpackDefinitionInvalidException();
		}

		this.definition = definition;
		Type = type;
	}

	/// <summary>Код предмета, за яким FiveM знаходить його модель та вигляд.</summary>
	public CatalogCode Code => definition.InventoryTemplate.Code;

	/// <summary>Стать, для якої призначено цей рюкзак.</summary>
	public ClothingGender Gender => definition.Gender;

	/// <summary>Початковий тип, визначений для коду предмета.</summary>
	public ClothingBackpackType DefaultType => definition.DefaultType;

	/// <summary>Поточний тип рюкзака.</summary>
	public ClothingBackpackType Type { get; private set; }

	/// <summary>Кількість доступних слотів за поточним типом.</summary>
	public int SlotCount => Type switch
	{
		ClothingBackpackType.Pouch => 10,
		ClothingBackpackType.Backpack => 20,
		ClothingBackpackType.Bag => 30,
		_ => throw new ClothingBackpackDefinitionInvalidException()
	};

	/// <summary>Наступний тип для розширення або <see langword="null"/>, якщо місткість уже найбільша.</summary>
	public ClothingBackpackType? NextType => Type switch
	{
		ClothingBackpackType.Pouch => ClothingBackpackType.Backpack,
		ClothingBackpackType.Backpack => ClothingBackpackType.Bag,
		ClothingBackpackType.Bag => throw new NotImplementedException(),
		_ => null
	};

	/// <summary>Підвищує тип на один рівень.</summary>
	public void UpgradeType()
	{
		Type = NextType ?? throw new ClothingBackpackTypeUpgradeUnavailableException();
	}

	/// <inheritdoc />
	public override InventoryWeight? MaximumWeight => new(SlotCount * 1_000L);

	/// <inheritdoc />
	protected override int? MaximumSlotCount => SlotCount;

	/// <inheritdoc />
	protected override InventoryWeight CalculateWeight(InventoryWeight contentsWeight)
	{
		return definition.InventoryTemplate.Weight + contentsWeight;
	}

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		return slot <= SlotCount && item is not ClothingBackpack;
	}

	private static ClothingBackpackType GetDefaultType(ClothingBackpackDefinition definition)
	{
		ArgumentNullException.ThrowIfNull(definition);
		return definition.DefaultType;
	}
}
