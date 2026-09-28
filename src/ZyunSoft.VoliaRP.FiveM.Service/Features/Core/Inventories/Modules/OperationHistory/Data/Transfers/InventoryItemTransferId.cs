using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data.Transfers;

/// <summary>
/// Типізований ідентифікатор переміщення екземпляра предмета.
/// </summary>
public readonly record struct InventoryItemTransferId
{
	public InventoryItemTransferId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new InventoryItemTransferIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
