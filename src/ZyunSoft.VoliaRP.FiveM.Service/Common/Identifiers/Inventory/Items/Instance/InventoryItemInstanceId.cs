using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

/// <summary>
/// Типізований ідентифікатор екземпляра предмета.
/// </summary>
public readonly record struct InventoryItemInstanceId
{
	public InventoryItemInstanceId(long value)
	{
		if (value <= 0)
		{
			throw new InventoryItemInstanceIdInvalidException();
		}

		Value = value;
	}

	public long Value { get; }

	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
