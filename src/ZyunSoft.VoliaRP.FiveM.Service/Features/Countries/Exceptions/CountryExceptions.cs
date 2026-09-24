using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Exceptions;

/// <summary>
/// Базовий виняток фічі країн.
/// </summary>
public abstract class CountryException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null) : DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(CountryException));

/// <summary>
/// Виникає, коли ідентифікатор країни не є додатним.
/// </summary>
public sealed class CountryIdInvalidException : CountryException
{
	public CountryIdInvalidException()
		: base(
			"country_id_invalid",
			"CountryIdInvalid",
			"Ідентифікатор країни має бути більшим за нуль.")
	{
	}
}

/// <summary>
/// Виникає, коли код країни не є дволітерним ISO-кодом.
/// </summary>
public sealed class CountryCodeInvalidException : CountryException
{
	public CountryCodeInvalidException()
		: base(
			"country_code_invalid",
			"CountryCodeInvalid",
			"Код країни має бути дволітерним ISO-кодом.")
	{
	}
}

/// <summary>
/// Доступ для країни обмежений.
/// </summary>
public sealed class CountryAccessDeniedException(
	string? countryCode = null,
	string? reason = null)
	: CountryException(
		"country_access_denied",
		"CountryAccessDenied",
		"Доступ до сервера з вашого регіону обмежений.",
		403)
{
	public string? CountryCode { get; } = countryCode;

	public string? Reason { get; } = reason;
}

/// <summary>
/// Базовий виняток перевірки обмежень країни.
/// </summary>
public abstract class CountryRestrictionException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: CountryException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(CountryException));

/// <summary>
/// Для перевірки доступу не передано IP-адресу.
/// </summary>
public sealed class CountryRestrictionIpRequiredException()
	: CountryRestrictionException(
		"country_restriction_ip_required",
		"CountryRestrictionIpRequired",
		"Для перевірки доступу необхідно передати IP-адресу.",
		400);
