using System.Collections.ObjectModel;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Описує слот і типи предметів, які можна в нього помістити.
/// </summary>
public sealed class InventorySlotDefinition
{
	private readonly HashSet<InventoryItemType> acceptedItemTypes;

	/// <summary>
	/// Створює опис слота.
	/// </summary>
	/// <param name="slot">Номер слота.</param>
	/// <param name="acceptedItemTypes">Типи предметів, дозволені в цьому слоті.</param>
	/// <exception cref="InventorySlotInvalidException">Номер слота некоректний.</exception>
	/// <exception cref="InventorySlotItemTypesRequiredException">Не вказано дозволених типів предметів.</exception>
	/// <exception cref="InventoryItemTypeInvalidException">Один із типів предметів некоректний.</exception>
	/// <exception cref="InventorySlotItemTypeDuplicateException">Тип предмета повторюється.</exception>
	public InventorySlotDefinition(
		InventorySlot slot,
		params InventoryItemType[] acceptedItemTypes)
		: this(slot, acceptedItemTypes, false)
	{
	}

	/// <summary>Створює слот, який приймає будь-який тип предмета.</summary>
	public InventorySlotDefinition(InventorySlot slot)
		: this(slot, [], true)
	{
	}

	private InventorySlotDefinition(
		InventorySlot slot,
		InventoryItemType[] acceptedItemTypes,
		bool acceptsAnyItemType)
	{
		if (slot.Value <= 0)
		{
			throw new InventorySlotInvalidException();
		}

		ArgumentNullException.ThrowIfNull(acceptedItemTypes);
		if (acceptedItemTypes.Length == 0 && !acceptsAnyItemType)
		{
			throw new InventorySlotItemTypesRequiredException();
		}

		this.acceptedItemTypes = [.. acceptedItemTypes];
		if (this.acceptedItemTypes.Any(static itemType => itemType.Value <= 0))
		{
			throw new InventoryItemTypeInvalidException();
		}

		if (this.acceptedItemTypes.Count != acceptedItemTypes.Length)
		{
			throw new InventorySlotItemTypeDuplicateException();
		}

		Slot = slot;
		AcceptedItemTypes = new ReadOnlyCollection<InventoryItemType>([.. acceptedItemTypes]);
		AcceptsAnyItemType = acceptsAnyItemType;
	}

	/// <summary>
	/// Номер слота.
	/// </summary>
	public InventorySlot Slot { get; }

	/// <summary>
	/// Дозволені типи предметів.
	/// </summary>
	public IReadOnlyCollection<InventoryItemType> AcceptedItemTypes { get; }

	/// <summary>
	/// Визначає, чи слот приймає будь-який зареєстрований тип предмета.
	/// </summary>
	public bool AcceptsAnyItemType { get; }

	/// <summary>
	/// Перевіряє, чи дозволений тип предмета в цьому слоті.
	/// </summary>
	/// <param name="itemType">Тип предмета.</param>
	/// <returns><see langword="true"/>, якщо тип дозволений.</returns>
	public bool Accepts(InventoryItemType itemType)
	{
		return AcceptsAnyItemType || acceptedItemTypes.Contains(itemType);
	}
}
