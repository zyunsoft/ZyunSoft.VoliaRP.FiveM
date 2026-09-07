using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;

/// <summary>
/// Типізований ідентифікатор визначення предмета.
/// </summary>
public readonly record struct ItemDefinitionId
{
	public ItemDefinitionId(long value)
	{
		if (value <= 0)
		{
			throw new ItemDefinitionIdInvalidException();
		}

		Value = value;
	}

	public long Value { get; }

	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
