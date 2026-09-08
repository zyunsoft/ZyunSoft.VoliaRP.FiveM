using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.CountryCode.Exceptions;

/// <summary>
/// Базовий виняток типізованого коду країни.
/// </summary>
public abstract class CountryCodeException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(CountryCodeException));

/// <summary>
/// Виникає, коли код країни не є дволітерним ISO-кодом.
/// </summary>
public sealed class CountryCodeInvalidException()
	: CountryCodeException(
		"country_code_invalid",
		"CountryCodeInvalid",
		"Код країни має бути дволітерним ISO-кодом.");
