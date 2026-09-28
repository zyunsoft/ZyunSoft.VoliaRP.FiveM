using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Тип актора, який виконав операцію над предметами.
/// </summary>
public readonly record struct InventoryOperationActorType : IComparable<InventoryOperationActorType>
{
	public InventoryOperationActorType(short value)
	{
		if (value <= 0)
		{
			throw new InventoryOperationActorTypeInvalidException();
		}

		Value = value;
	}

	public short Value { get; }

	public int CompareTo(InventoryOperationActorType other)
	{
		return Value.CompareTo(other.Value);
	}

	public static bool operator <(InventoryOperationActorType left, InventoryOperationActorType right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryOperationActorType left, InventoryOperationActorType right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryOperationActorType left, InventoryOperationActorType right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryOperationActorType left, InventoryOperationActorType right)
	{
		return left.CompareTo(right) >= 0;
	}
}
