using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;

/// <summary>
/// Конкретний екземпляр предмета.
/// </summary>
public class InventoryItem
{
	public const long RemovedQuantity = 0;

	protected internal InventoryItem(
		ItemInstanceId id,
		InventoryItemData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		if (data.Quantity < RemovedQuantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		Id = id;
		Data = data;
	}

	/// <summary>
	/// Ідентифікатор екземпляра предмета.
	/// </summary>
	public ItemInstanceId Id { get; }

	/// <summary>
	/// Дані екземпляра предмета.
	/// </summary>
	public InventoryItemData Data { get; }

	/// <summary>
	/// Зберігає конкретний тип предмета після зміни його спільного стану.
	/// </summary>
	protected virtual InventoryItem WithData(InventoryItemData data)
	{
		return new(Id, data);
	}

	internal bool IsRemoved => Data.Quantity == RemovedQuantity;

	internal long GetWeightGrams()
	{
		return checked(Data.Definition.UnitWeightGrams * Data.Quantity);
	}

	internal bool CanStackWith(InventoryItem other)
	{
		ArgumentNullException.ThrowIfNull(other);

		return !IsRemoved
			&& !other.IsRemoved
			&& Data.Definition.Id == other.Data.Definition.Id
			&& Data.Definition.IsStackable
			&& other.Data.Definition.IsStackable;
	}

	internal bool CanAddQuantity(long quantity)
	{
		return !IsRemoved
			&& quantity > 0
			&& Data.Definition.IsStackable
			&& quantity <= Data.Definition.MaxStackQuantity - Data.Quantity;
	}

	internal InventoryItem MergeInto(InventoryItem target)
	{
		ArgumentNullException.ThrowIfNull(target);

		if (!CanStackWith(target))
		{
			throw new InventorySlotOccupiedException();
		}

		return target.AddQuantity(Data.Quantity);
	}

	internal InventoryItemQuantityTransfer TransferQuantityTo(
		InventoryItem target,
		long quantity)
	{
		ArgumentNullException.ThrowIfNull(target);
		EnsureCanTransferQuantity(quantity);

		if (!CanStackWith(target))
		{
			throw new InventorySlotOccupiedException();
		}

		return new(
			DecreaseQuantity(quantity),
			target.AddQuantity(quantity));
	}

	internal void EnsureCanTransferQuantity(long quantity)
	{
		if (IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}

		if (quantity <= 0 || quantity > Data.Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}
	}

	internal InventoryItem AddQuantity(long quantity)
	{
		if (IsRemoved)
		{
			throw new InventoryItemRemovedException();
		}

		if (quantity <= 0)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		var newQuantity = checked(Data.Quantity + quantity);
		if (newQuantity > Data.Definition.MaxStackQuantity)
		{
			throw new InventoryItemStackLimitExceededException();
		}

		return WithData(
			Data with
			{
				Quantity = newQuantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem RestoreQuantity(long quantity)
	{
		if (!IsRemoved)
		{
			throw new InventoryItemAlreadyActiveException();
		}

		if (quantity <= RemovedQuantity ||
			(!Data.Definition.IsStackable && quantity != 1) ||
			(Data.Definition.IsStackable && quantity > Data.Definition.MaxStackQuantity))
		{
			throw new InventoryItemQuantityInvalidException();
		}

		return WithData(
			Data with
			{
				Quantity = quantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem DecreaseQuantity(long quantity)
	{
		if (IsRemoved || quantity <= 0 || quantity > Data.Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		return WithData(
			Data with
			{
				Quantity = Data.Quantity == quantity
					? RemovedQuantity
					: Data.Quantity - quantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem Remove()
	{
		if (IsRemoved)
		{
			throw new InventoryItemRemovedException();
		}

		return WithData(
			Data with
			{
				Quantity = RemovedQuantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem MarkUpdated()
	{
		if (IsRemoved)
		{
			throw new InventoryItemRemovedException();
		}

		return WithData(
			Data with
			{
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem SplitQuantity(long quantity)
	{
		if (!Data.Definition.IsStackable)
		{
			throw new InventoryItemSplitNotStackableException();
		}

		if (quantity <= 0 || quantity >= Data.Quantity)
		{
			throw new InventoryItemSplitQuantityInvalidException();
		}

		return DecreaseQuantity(quantity);
	}
}
