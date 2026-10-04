using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs.Exceptions;

/// <summary>
/// Базовий виняток спільних операцій з каталогами.
/// </summary>
public abstract class CatalogException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(code, messageKey, defaultMessage, statusCode, typeof(CatalogException))
{
}

/// <summary>Код каталогу порожній або задовгий.</summary>
public sealed class CatalogCodeInvalidException()
	: CatalogException(
		"catalog_code_invalid",
		"CatalogCodeInvalid",
		"Код каталогу має містити від 1 до 128 символів.")
{
}
