using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

/// <summary>
/// Реєстр типів власників, через які предмет може бути вкладений в інший інвентар.
/// </summary>
public sealed class InventoryItemOwnershipOptions
{
	private readonly HashSet<short> ownerTypeValues = [];

	public IReadOnlyCollection<short> OwnerTypeValues => ownerTypeValues;

	public void AddOwnerType(InventoryOwnerType ownerType)
	{
		if (ownerType.Value <= 0)
		{
			throw new ArgumentOutOfRangeException(nameof(ownerType));
		}

		_ = ownerTypeValues.Add(ownerType.Value);
	}
}
