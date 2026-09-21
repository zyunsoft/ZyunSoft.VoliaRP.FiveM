using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

/// <summary>
/// Розширюваний тип визначення предмета.
/// </summary>
public readonly record struct InventoryItemType : IComparable<InventoryItemType>
{
	public InventoryItemType(short value)
	{
		if (value <= 0)
		{
			throw new InventoryItemTypeInvalidException();
		}

		Value = value;
	}

	public short Value { get; }

	public int CompareTo(InventoryItemType other)
	{
		return Value.CompareTo(other.Value);
	}

	public static bool operator <(InventoryItemType left, InventoryItemType right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryItemType left, InventoryItemType right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryItemType left, InventoryItemType right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryItemType left, InventoryItemType right)
	{
		return left.CompareTo(right) >= 0;
	}
}
