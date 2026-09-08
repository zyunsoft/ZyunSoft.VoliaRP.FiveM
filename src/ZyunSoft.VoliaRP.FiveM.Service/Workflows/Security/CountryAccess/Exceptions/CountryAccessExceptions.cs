using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Exceptions;

/// <summary>
/// Базовий виняток workflow перевірки доступу за країною.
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
public sealed class BlockedCountryException(string? countryCode = null)
	: CountryAccessException(
		"country_blocked",
		"CountryBlocked",
		"Доступ до сервера з вашого регіону обмежений.",
		403)
{
	public string? CountryCode { get; } = countryCode;
}

/// <summary>
/// Для перевірки доступу не передано IP-адресу.
/// </summary>
public sealed class CountryAccessIpRequiredException()
	: CountryAccessException(
		"country_access_ip_required",
		"CountryAccessIpRequired",
		"Для перевірки доступу необхідно передати IP-адресу.",
		400);
