using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Тип джерела, яке ініціювало операцію над предметами.
/// </summary>
public readonly record struct InventoryOperationSourceType : IComparable<InventoryOperationSourceType>
{
	public InventoryOperationSourceType(short value)
	{
		if (value <= 0)
		{
			throw new InventoryOperationSourceTypeInvalidException();
		}

		Value = value;
	}

	public short Value { get; }

	public int CompareTo(InventoryOperationSourceType other)
	{
		return Value.CompareTo(other.Value);
	}

	public static bool operator <(InventoryOperationSourceType left, InventoryOperationSourceType right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryOperationSourceType left, InventoryOperationSourceType right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryOperationSourceType left, InventoryOperationSourceType right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryOperationSourceType left, InventoryOperationSourceType right)
	{
		return left.CompareTo(right) >= 0;
	}
}
