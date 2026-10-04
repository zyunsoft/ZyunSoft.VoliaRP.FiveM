using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination.Exceptions;

/// <summary>
/// Базовий виняток спільних операцій посторінкового читання.
/// </summary>
public abstract class PaginationException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(code, messageKey, defaultMessage, statusCode, typeof(PaginationException))
{
}

/// <summary>Курсор або ліміт сторінки мають некоректні значення.</summary>
public sealed class PageRequestInvalidException()
	: PaginationException(
		"page_request_invalid",
		"PageRequestInvalid",
		"Курсор або ліміт сторінки мають некоректні значення.")
{
}
