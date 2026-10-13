using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Рюкзак є предметом інвентаря з власними слотами та предметом розширення.</summary>
public sealed class Backpack : Inventory
{
	/// <summary>Окремий слот для придбаного предмета розширення.</summary>
	public const int ExpansionSlot = 31;

	private readonly BackpackDefinition definition;

	/// <summary>Створює новий порожній рюкзак за визначенням.</summary>
	public Backpack(BackpackDefinition definition)
		: this(Guid.NewGuid(), definition)
	{
	}

	/// <summary>Відновлює рюкзак зі сховища.</summary>
	internal Backpack(Guid id, BackpackDefinition definition, long revision = 0)
		: base(id, InventoryOwnerTypeCodes.Item, revision)
	{
		this.definition = definition ?? throw new ArgumentNullException(nameof(definition));
	}

	/// <summary>Код предмета, за яким FiveM знаходить його модель та вигляд.</summary>
	public CatalogCode Code => definition.Code;

	/// <summary>Початкова кількість звичайних слотів.</summary>
	public int InitialSlotCount => definition.InitialSlotCount;

	/// <summary>Поточна місткість з урахуванням установленого предмета розширення.</summary>
	public int SlotCount => GetExpansionItem()?.ResultingSlotCount ?? InitialSlotCount;

	/// <summary>Повертає предмет розширення або <see langword="null"/>.</summary>
	public BackpackExpansionItem? GetExpansionItem()
	{
		return Items.GetValueOrDefault(ExpansionSlot) as BackpackExpansionItem;
	}

	/// <inheritdoc />
	public override InventoryWeight? MaximumWeight => new(SlotCount * 1_000L);

	/// <inheritdoc />
	protected override int? MaximumSlotCount => ExpansionSlot;

	/// <inheritdoc />
	protected override InventoryWeight CalculateWeight(InventoryWeight contentsWeight)
	{
		return definition.InventoryTemplate.Weight + contentsWeight;
	}

	/// <inheritdoc />
	protected override bool IsItemAllowedInSlot(int slot, InventoryItem item)
	{
		if (slot == ExpansionSlot)
		{
			return item is BackpackExpansionItem expansionItem
				&& expansionItem.RequiredSlotCount == SlotCount;
		}

		return slot <= SlotCount && item is not BackpackExpansionItem and not Backpack;
	}

	/// <inheritdoc />
	protected override void EnsureCanRemoveItem(int slot, InventoryItem item)
	{
		if (slot == ExpansionSlot)
		{
			throw new BackpackExpansionCannotBeRemovedException();
		}
	}

	/// <inheritdoc />
	protected override void EnsureCanReplaceItem(int slot, InventoryItem item, InventoryItem replacement)
	{
		if (slot == ExpansionSlot
			&& item is BackpackExpansionItem
			&& replacement is BackpackExpansionItem nextExpansion
			&& nextExpansion.RequiredSlotCount == SlotCount)
		{
			return;
		}

		base.EnsureCanReplaceItem(slot, item, replacement);
	}

	/// <summary>Перевіряє підтримувані базові рівні місткості.</summary>
	internal static bool SupportsCapacity(int slotCount)
	{
		return slotCount is 10 or 20 or 30;
	}

	/// <summary>Перевіряє послідовне розширення на один рівень.</summary>
	internal static bool SupportsUpgrade(int requiredSlotCount, int resultingSlotCount)
	{
		return (requiredSlotCount, resultingSlotCount) is (10, 20) or (20, 30);
	}

}
