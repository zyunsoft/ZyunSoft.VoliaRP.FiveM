using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

/// <summary>
/// Тип інвентаря власника.
/// </summary>
public readonly record struct InventoryType : IComparable<InventoryType>
{
	public InventoryType(short value)
	{
		if (value <= 0)
		{
			throw new InventoryTypeInvalidException();
		}

		Value = value;
	}

	public short Value { get; }

	public int CompareTo(InventoryType other)
	{
		return Value.CompareTo(other.Value);
	}

	public static bool operator <(InventoryType left, InventoryType right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryType left, InventoryType right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryType left, InventoryType right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryType left, InventoryType right)
	{
		return left.CompareTo(right) >= 0;
	}
}
