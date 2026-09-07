using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Operation;

/// <summary>
/// Типізований ідентифікатор операції над предметами.
/// </summary>
public readonly record struct ItemOperationId
{
	public ItemOperationId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new ItemOperationIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
