using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Exceptions;

public abstract class InventoryTemplateException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryTemplateException))
{
}

public sealed class InventoryTemplateRequiredException : InventoryTemplateException
{
	public InventoryTemplateRequiredException()
		: base("inventory_template_required", "InventoryTemplateRequired", "Шаблон інвентаря є обов'язковим.")
	{
	}
}

public sealed class InventoryTemplateIdentityMismatchException : InventoryTemplateException
{
	public InventoryTemplateIdentityMismatchException()
		: base("inventory_template_identity_mismatch", "InventoryTemplateIdentityMismatch", "Шаблон інвентаря не відповідає його ідентифікатору.")
	{
	}
}
