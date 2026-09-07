using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Transfers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Transfers;

/// <summary>
/// Типізований ідентифікатор переміщення предмета.
/// </summary>
public readonly record struct InventoryTransferId
{
	public InventoryTransferId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new InventoryTransferIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
