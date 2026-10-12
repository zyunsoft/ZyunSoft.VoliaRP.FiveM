using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Exceptions;

/// <summary>
/// Базовий виняток модуля окремих предметів одягу.
/// </summary>
public abstract class ClothingItemsException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: ClothingException(code, messageKey, defaultMessage, statusCode, resourceType)
{
}
