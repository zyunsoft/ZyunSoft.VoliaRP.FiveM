using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;

/// <summary>
/// Типізований ідентифікатор операції над предметами.
/// </summary>
public readonly record struct InventoryOperationId
{
	public InventoryOperationId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new InventoryOperationIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
