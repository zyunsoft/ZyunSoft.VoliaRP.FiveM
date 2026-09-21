using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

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
