using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

/// <summary>
/// Типізований ідентифікатор операції над предметами.
/// </summary>
public readonly record struct OperationId
{
	public OperationId(Guid value)
	{
		if (value == Guid.Empty)
		{
			throw new OperationIdInvalidException();
		}

		Value = value;
	}

	public Guid Value { get; }

	public override string ToString()
	{
		return Value.ToString();
	}
}
