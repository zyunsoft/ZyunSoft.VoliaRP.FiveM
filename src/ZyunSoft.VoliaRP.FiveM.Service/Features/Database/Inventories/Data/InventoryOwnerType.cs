using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

/// <summary>
/// Тип сутності, якій належить інвентар.
/// </summary>
public readonly record struct InventoryOwnerType : IComparable<InventoryOwnerType>
{
	public InventoryOwnerType(short value)
	{
		if (value <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		Value = value;
	}

	public short Value { get; }

	public int CompareTo(InventoryOwnerType other)
	{
		return Value.CompareTo(other.Value);
	}

	public static bool operator <(InventoryOwnerType left, InventoryOwnerType right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryOwnerType left, InventoryOwnerType right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryOwnerType left, InventoryOwnerType right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryOwnerType left, InventoryOwnerType right)
	{
		return left.CompareTo(right) >= 0;
	}
}
