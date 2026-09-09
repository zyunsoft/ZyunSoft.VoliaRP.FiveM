using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Exceptions;

public abstract class InventoryItemDefinitionException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryItemDefinitionException))
{
}

public sealed class InventoryItemDefinitionRequiredException : InventoryItemDefinitionException
{
	public InventoryItemDefinitionRequiredException()
		: base(
			"inventory_item_definition_required",
			"InventoryItemDefinitionRequired",
			"Визначення предмета не знайдено.")
	{
	}
}
