using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

/// <summary>
/// Конкретний екземпляр предмета.
/// </summary>
public sealed class InventoryItem
{
	public const int RemovedQuantity = 0;

	internal InventoryItem(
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

	internal bool CanAddQuantity(int quantity)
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
		int quantity)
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

	internal void EnsureCanTransferQuantity(int quantity)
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

	internal InventoryItem AddQuantity(int quantity)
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

		return new InventoryItem(
			Id,
			Data with
			{
				Quantity = newQuantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem RestoreQuantity(int quantity)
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

		return new InventoryItem(
			Id,
			Data with
			{
				Quantity = quantity,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem DecreaseQuantity(int quantity)
	{
		if (IsRemoved || quantity <= 0 || quantity > Data.Quantity)
		{
			throw new InventoryItemQuantityInvalidException();
		}

		return new InventoryItem(
			Id,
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

		return new InventoryItem(
			Id,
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

		return new InventoryItem(
			Id,
			Data with
			{
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	internal InventoryItem SplitQuantity(int quantity)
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
