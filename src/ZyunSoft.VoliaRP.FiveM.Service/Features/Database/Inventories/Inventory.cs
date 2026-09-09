using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;

/// <summary>
/// Агрегат конкретного інвентаря.
/// </summary>
public sealed class Inventory
{
	public static Inventory Create(
		InventoryId id,
		InventoryTemplate template)
	{
		ArgumentNullException.ThrowIfNull(template);

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new Inventory(
			id,
			new InventoryData(
				template,
				0,
				[],
				now,
				now));
	}

	internal Inventory(InventoryId id, InventoryData data)
	{
		ArgumentNullException.ThrowIfNull(data);
		ArgumentNullException.ThrowIfNull(data.Template);
		ArgumentNullException.ThrowIfNull(data.Contents);

		if (data.Template.OwnerType != id.OwnerType ||
			data.Template.Type != id.Type)
		{
			throw new InventoryTemplateIdentityMismatchException();
		}

		if (data.CurrentWeightGrams < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		HashSet<int> occupiedSlots = [];
		HashSet<ItemInstanceId> assignedItems = [];
		foreach (InventoryContent content in data.Contents)
		{
			if (content.SlotIndex < 0)
			{
				throw new InventoryContentSlotInvalidException();
			}

			if (!occupiedSlots.Add(content.SlotIndex))
			{
				throw new InventoryContentSlotAlreadyOccupiedException();
			}

			if (!assignedItems.Add(content.ItemInstanceId))
			{
				throw new InventoryContentAlreadyAssignedException();
			}
		}

		Id = id;
		Data = data;
	}

	public InventoryId Id { get; }

	public InventoryData Data { get; }

	internal InventoryContent? GetContentAt(int slotIndex)
	{
		EnsureSlotIndex(slotIndex);
		return Data.Contents.FirstOrDefault(content => content.SlotIndex == slotIndex);
	}

	/// <summary>
	/// Повертає інвентарь із доданим предметом.
	/// </summary>
	internal Inventory PlaceItem(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		return PlaceItem(item, GetFirstAvailableSlot());
	}

	internal Inventory PlaceItem(InventoryItem item, int slotIndex)
	{
		ArgumentNullException.ThrowIfNull(item);
		EnsureSlotIndex(slotIndex);

		if (GetContentAt(slotIndex) is not null)
		{
			throw new InventorySlotOccupiedException();
		}

		var newWeight = Data.CurrentWeightGrams + item.GetWeightGrams();
		if (Data.Template.MaxWeightGrams is { } maxWeight && newWeight > maxWeight)
		{
			throw new InventoryWeightLimitExceededException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new Inventory(
			Id,
			Data with
			{
				CurrentWeightGrams = newWeight,
				Contents = [.. Data.Contents, new InventoryContent(item.Id, slotIndex, now, now)],
				UpdatedAt = now
			});
	}

	internal Inventory MoveItem(InventoryItem item, int targetSlotIndex)
	{
		ArgumentNullException.ThrowIfNull(item);
		EnsureSlotIndex(targetSlotIndex);

		InventoryContent content = Data.Contents.FirstOrDefault(
			current => current.ItemInstanceId == item.Id)
			?? throw new InventoryItemNotFoundException();

		if (content.SlotIndex == targetSlotIndex)
		{
			return this;
		}

		if (GetContentAt(targetSlotIndex) is not null)
		{
			throw new InventorySlotOccupiedException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		InventoryContent movedContent = content with
		{
			SlotIndex = targetSlotIndex,
			UpdatedAt = now
		};

		return new Inventory(
			Id,
			Data with
			{
				Contents = [.. Data.Contents.Select(current => current == content ? movedContent : current)],
				UpdatedAt = now
			});
	}

	internal Inventory ReplaceItem(
		InventoryItem item,
		InventoryItem replacement)
	{
		ArgumentNullException.ThrowIfNull(item);
		ArgumentNullException.ThrowIfNull(replacement);

		if (item.Id != replacement.Id)
		{
			throw new InventoryItemNotFoundException();
		}

		if (Data.Contents.All(content => content.ItemInstanceId != item.Id))
		{
			throw new InventoryItemNotFoundException();
		}

		var newWeight = checked(
			Data.CurrentWeightGrams
			- item.GetWeightGrams()
			+ replacement.GetWeightGrams());
		if (newWeight < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		if (newWeight > Data.CurrentWeightGrams &&
			Data.Template.MaxWeightGrams is { } maxWeight &&
			newWeight > maxWeight)
		{
			throw new InventoryWeightLimitExceededException();
		}

		return new Inventory(
			Id,
			Data with
			{
				CurrentWeightGrams = newWeight,
				UpdatedAt = DateTimeOffset.UtcNow
			});
	}

	/// <summary>
	/// Повертає інвентарь без предмета.
	/// </summary>
	internal Inventory RemoveItem(InventoryItem item)
	{
		ArgumentNullException.ThrowIfNull(item);

		InventoryContent content = Data.Contents.FirstOrDefault(
			content => content.ItemInstanceId == item.Id)
			?? throw new InventoryItemNotFoundException();

		var newWeight = Data.CurrentWeightGrams - item.GetWeightGrams();
		if (newWeight < 0)
		{
			throw new InventoryWeightInvalidException();
		}

		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new Inventory(
			Id,
			Data with
			{
				CurrentWeightGrams = newWeight,
				Contents = [.. Data.Contents.Where(current => current != content)],
				UpdatedAt = now
			});
	}

	private int GetFirstAvailableSlot()
	{
		HashSet<int> occupiedSlots = [.. Data.Contents.Select(static content => content.SlotIndex)];
		for (var index = 0; Data.Template.SlotCount is null || index < Data.Template.SlotCount; index++)
		{
			if (!occupiedSlots.Contains(index))
			{
				return index;
			}
		}

		throw new InventorySlotUnavailableException();
	}

	private void EnsureSlotIndex(int slotIndex)
	{
		if (slotIndex < 0 ||
			(Data.Template.SlotCount is { } slotCount && slotIndex >= slotCount))
		{
			throw new InventoryContentSlotInvalidException();
		}
	}
}
