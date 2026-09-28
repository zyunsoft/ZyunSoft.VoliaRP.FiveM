using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

/// <summary>
/// Складений ідентифікатор конкретного інвентаря.
/// </summary>
public readonly record struct InventoryId : IComparable<InventoryId>
{
	public static InventoryId For(IInventoryOwner owner, InventoryType type)
	{
		ArgumentNullException.ThrowIfNull(owner);
		return new InventoryId(owner.InventoryOwnerType, owner.InventoryOwnerId, type);
	}

	public InventoryId(
		InventoryOwnerType ownerType,
		long ownerId,
		InventoryType type)
	{
		if (ownerType.Value <= 0)
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		if (ownerId <= 0)
		{
			throw new InventoryOwnerIdInvalidException();
		}

		if (type.Value <= 0)
		{
			throw new InventoryTypeInvalidException();
		}

		OwnerType = ownerType;
		OwnerId = ownerId;
		Type = type;
	}

	public InventoryOwnerType OwnerType { get; }

	public long OwnerId { get; }

	public InventoryType Type { get; }

	public int CompareTo(InventoryId other)
	{
		var comparison = OwnerType.CompareTo(other.OwnerType);
		if (comparison != 0)
		{
			return comparison;
		}

		comparison = OwnerId.CompareTo(other.OwnerId);
		return comparison != 0
			? comparison
			: Type.CompareTo(other.Type);
	}

	public static bool operator <(InventoryId left, InventoryId right)
	{
		return left.CompareTo(right) < 0;
	}

	public static bool operator <=(InventoryId left, InventoryId right)
	{
		return left.CompareTo(right) <= 0;
	}

	public static bool operator >(InventoryId left, InventoryId right)
	{
		return left.CompareTo(right) > 0;
	}

	public static bool operator >=(InventoryId left, InventoryId right)
	{
		return left.CompareTo(right) >= 0;
	}

	public override string ToString()
	{
		return string.Create(
			CultureInfo.InvariantCulture,
			$"{OwnerType.Value}:{OwnerId}:{Type.Value}");
	}
}
