using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;

/// <summary>
/// Базовий тип предмета, який можна розмістити в інвентарі.
/// </summary>
public abstract class InventoryItem
{
	/// <summary>Створює предмет із новим ідентифікатором.</summary>
	/// <param name="maximumStackSize">Максимальна кількість однакових предметів у стеку.</param>
	/// <param name="quantity">Кількість предметів у цьому екземплярі.</param>
	protected InventoryItem(int maximumStackSize = 1, int quantity = 1)
		: this(Guid.NewGuid(), maximumStackSize, quantity)
	{
	}

	/// <summary>Створює екземпляр предмета за спільними правилами його шаблону.</summary>
	protected InventoryItem(InventoryItemTemplate template, int quantity = 1)
		: this(Guid.NewGuid(), template, quantity)
	{
	}

	/// <summary>
	/// Відновлює предмет із наявним ідентифікатором.
	/// </summary>
	/// <param name="id">GUID предмета.</param>
	/// <param name="maximumStackSize">Максимальна кількість однакових предметів у стеку.</param>
	/// <param name="quantity">Кількість предметів у цьому екземплярі.</param>
	protected InventoryItem(Guid id, int maximumStackSize = 1, int quantity = 1)
	{
		if (id == Guid.Empty)
		{
			throw new InventoryItemIdInvalidException();
		}
		if (maximumStackSize <= 0)
		{
			throw new InventoryItemMaximumStackSizeInvalidException();
		}
		if (quantity <= 0 || quantity > maximumStackSize)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		Id = id;
		MaximumStackSize = maximumStackSize;
		Quantity = quantity;
	}

	/// <summary>Відновлює екземпляр предмета за спільними правилами його шаблону.</summary>
	protected InventoryItem(Guid id, InventoryItemTemplate template, int quantity = 1)
		: this(id, GetMaximumStackSize(template), quantity)
	{
	}

	private static int GetMaximumStackSize(InventoryItemTemplate template)
	{
		ArgumentNullException.ThrowIfNull(template);
		return template.MaximumStackSize;
	}

	/// <summary>
	/// Унікальний ідентифікатор предмета. Для інвентаря це також його ідентифікатор.
	/// </summary>
	public Guid Id { get; }

	/// <summary>
	/// Вага всієї кількості предмета в цьому стеку.
	/// </summary>
	public InventoryWeight Weight => CalculateWeight(Quantity);

	/// <summary>Поточна кількість предметів у стеку.</summary>
	public int Quantity { get; private set; }

	/// <summary>Найбільша кількість однакових предметів у стеку.</summary>
	public int MaximumStackSize { get; }

	/// <summary>Чи було предмет остаточно знищено.</summary>
	public bool IsDestroyed { get; private set; }

	/// <summary>Чи може цей тип предмета утворювати стек.</summary>
	public bool IsStackable => MaximumStackSize > 1;

	/// <summary>
	/// Визначає, чи можуть предмети об'єднуватися в один стек.
	/// Похідний тип має уточнити сумісність, якщо вона залежить від стану предмета.
	/// </summary>
	public bool CanStackWith(InventoryItem other)
	{
		ArgumentNullException.ThrowIfNull(other);

		return IsStackable
			&& other.IsStackable
			&& MaximumStackSize == other.MaximumStackSize
			&& GetType() == other.GetType()
			&& CalculateWeight(1) == other.CalculateWeight(1)
			&& IsStackCompatibleWith(other)
			&& other.IsStackCompatibleWith(this);
	}

	internal void EnsureCanStackWith(InventoryItem other)
	{
		if (!CanStackWith(other))
		{
			throw new InventoryItemStackIncompatibleException();
		}
	}

	/// <summary>
	/// Змінює кількість у стеку, попередньо перевіривши ліміти ваги вкладених інвентарів.
	/// </summary>
	/// <param name="quantity">Нова кількість предметів.</param>
	public InventoryOperationItemChange? ChangeQuantity(int quantity)
	{
		if (quantity <= 0 || quantity > MaximumStackSize)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		if (quantity == Quantity)
		{
			return null;
		}

		var previousQuantity = Quantity;
		InventoryWeight previousWeight = Weight;
		EnsureWeightChangeAllowed(CalculateWeight(quantity));
		Quantity = quantity;
		return CreateStateChange(previousQuantity, previousWeight, Quantity, Weight);
	}

	/// <summary>
	/// Створює запис зміни стану предмета, якщо він зараз розміщений в інвентарі.
	/// </summary>
	protected InventoryOperationItemChange? CreateStateChange(
		int previousQuantity,
		InventoryWeight previousWeight,
		int quantity,
		InventoryWeight weight)
	{
		if (ParentInventory is not { } inventory)
		{
			return null;
		}

		var slot = inventory.GetSlotOf(this);
		return new(Id, inventory.Id, slot, previousQuantity, previousWeight, inventory.Id, slot, quantity, weight);
	}

	/// <summary>Розраховує вагу вмісту стека для заданої кількості.</summary>
	/// <param name="quantity">Кількість предметів у стеку.</param>
	/// <returns>Сумарна вага стека.</returns>
	protected abstract InventoryWeight CalculateWeight(int quantity);

	/// <summary>Перевіряє сумісність стану цього предмета зі станом іншого предмета того самого типу.</summary>
	protected virtual bool IsStackCompatibleWith(InventoryItem other)
	{
		return true;
	}

	/// <summary>
	/// Створює екземпляр цього типу предмета для відокремленої частини стека.
	/// Стаковані типи перевизначають метод і копіюють власні дані предмета.
	/// </summary>
	/// <param name="quantity">Кількість у новому стеку.</param>
	/// <returns>Новий предмет того самого типу.</returns>
	protected virtual InventoryItem CreateStack(int quantity)
	{
		throw new InventoryItemStackIncompatibleException();
	}

	internal InventoryItem CreateSplit(int quantity)
	{
		if (!IsStackable || quantity <= 0 || quantity >= Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		InventoryItem splitItem = CreateStack(quantity);
		if (ReferenceEquals(this, splitItem)
			|| splitItem.Id == Id
			|| splitItem.Quantity != quantity
			|| splitItem.ParentInventory is not null)
		{
			throw new InventoryItemStackIncompatibleException();
		}

		EnsureCanStackWith(splitItem);

		return splitItem;
	}

	/// <summary>
	/// Перевіряє ліміти всіх інвентарів над предметом перед зміною його ваги.
	/// Викликайте до зміни стану предмета, щоб у разі помилки він залишився незмінним.
	/// </summary>
	/// <param name="newWeight">Вага предмета після зміни.</param>
	protected void EnsureWeightChangeAllowed(InventoryWeight newWeight)
	{
		ParentInventory?.EnsureCanChangeItemWeight(this, newWeight);
	}

	/// <summary>
	/// Інвентар, у якому зараз розміщений предмет.
	/// </summary>
	internal Inventory? ParentInventory { get; private set; }

	internal void AttachTo(Inventory inventory)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		if (IsDestroyed)
		{
			throw new InventoryItemDestroyedException();
		}

		if (ParentInventory is not null)
		{
			throw new InventoryItemAlreadyPlacedException();
		}

		ParentInventory = inventory;
	}

	internal void MarkDestroyed()
	{
		if (ParentInventory is not null)
		{
			throw new InventoryItemAlreadyPlacedException();
		}
		if (IsDestroyed)
		{
			throw new InventoryItemDestroyedException();
		}

		IsDestroyed = true;
	}

	internal void DetachFrom(Inventory inventory)
	{
		if (ReferenceEquals(ParentInventory, inventory))
		{
			ParentInventory = null;
		}
	}
}
