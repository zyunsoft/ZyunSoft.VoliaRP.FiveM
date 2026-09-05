using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Exceptions;

/// <summary>
/// Базовий виняток фічі country access.
/// </summary>
public abstract class CountryAccessException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(CountryAccessException));

/// <summary>
/// Доступ обмежено для країни, визначеної за IP-адресою.
/// </summary>
public sealed class CountryBlockedException()
	: CountryAccessException(
		"country_blocked",
		"CountryBlocked",
		"Доступ до сервера з вашого регіону обмежений.",
		403);
