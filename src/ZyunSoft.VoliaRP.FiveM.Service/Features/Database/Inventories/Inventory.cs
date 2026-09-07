using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;

/// <summary>
/// Агрегат конкретного інвентаря.
/// </summary>
public sealed class Inventory
{
	private Inventory(InventoryId id, InventoryData data)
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

		if (data.Template.MaxWeightGrams is { } maxWeight && data.CurrentWeightGrams > maxWeight)
		{
			throw new InventoryWeightLimitExceededException();
		}

		HashSet<int> occupiedSlots = [];
		HashSet<InventoryItemInstanceId> assignedItems = [];
		foreach (InventoryContent content in data.Contents)
		{
			if (content.InventoryItemInstanceId.Value <= 0)
			{
				throw new InventoryContentInvalidException();
			}

			if (content.SlotIndex < 0 || content.SlotIndex >= data.Template.SlotCount)
			{
				throw new InventoryContentSlotInvalidException();
			}

			if (!occupiedSlots.Add(content.SlotIndex))
			{
				throw new InventoryContentSlotAlreadyOccupiedException();
			}

			if (!assignedItems.Add(content.InventoryItemInstanceId))
			{
				throw new InventoryContentAlreadyAssignedException();
			}
		}

		Id = id;
		Data = data;
	}

	public InventoryId Id { get; }

	public InventoryData Data { get; }

	/// <summary>
	/// Створює або відновлює агрегат із повним набором даних.
	/// Окремий прапорець IsNew не потрібен: ідентичність інвентаря складена й відома завжди.
	/// </summary>
	public static Inventory FromData(InventoryId id, InventoryData data)
	{
		return new Inventory(id, data);
	}
}
