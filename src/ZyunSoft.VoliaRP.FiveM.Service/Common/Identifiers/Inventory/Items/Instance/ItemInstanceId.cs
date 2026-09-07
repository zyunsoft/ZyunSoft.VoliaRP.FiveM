using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Instance;

/// <summary>
/// Типізований ідентифікатор екземпляра предмета.
/// </summary>
public readonly record struct ItemInstanceId
{
	public ItemInstanceId(long value)
	{
		if (value <= 0)
		{
			throw new ItemInstanceIdInvalidException();
		}

		Value = value;
	}

	public long Value { get; }

	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
