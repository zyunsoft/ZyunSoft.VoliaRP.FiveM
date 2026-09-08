using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;

/// <summary>
/// Складений ідентифікатор конкретного інвентаря.
/// </summary>
public readonly record struct InventoryId
{
	public InventoryId(
		InventoryOwnerType ownerType,
		long ownerId,
		InventoryType type)
	{
		if (!Enum.IsDefined(ownerType))
		{
			throw new InventoryOwnerTypeInvalidException();
		}

		if (ownerId <= 0)
		{
			throw new InventoryOwnerIdInvalidException();
		}

		if (!Enum.IsDefined(type))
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

	public override string ToString()
	{
		return string.Create(
			CultureInfo.InvariantCulture,
			$"{(short)OwnerType}:{OwnerId}:{(short)Type}");
	}
}
