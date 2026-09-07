using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Transfer.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Transfer;

/// <summary>
/// Типізований ідентифікатор переміщення предмета.
/// </summary>
public readonly record struct ItemTransferId
{
	public ItemTransferId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new ItemTransferIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
