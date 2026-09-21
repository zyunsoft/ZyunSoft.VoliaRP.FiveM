using System.Globalization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition;

/// <summary>
/// Типізований ідентифікатор визначення предмета.
/// </summary>
public readonly record struct InventoryItemDefinitionId
{
	public InventoryItemDefinitionId(long value)
	{
		if (value <= 0)
		{
			throw new InventoryItemDefinitionIdInvalidException();
		}

		Value = value;
	}

	public long Value { get; }

	public override string ToString()
	{
		return Value.ToString(CultureInfo.InvariantCulture);
	}
}
