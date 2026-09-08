using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Exceptions;

/// <summary>
/// Базовий виняток workflow перевірки обмежень країни.
/// </summary>
public abstract class CountryRestrictionException(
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
		resourceType ?? typeof(CountryRestrictionException));

/// <summary>
/// Для перевірки доступу не передано IP-адресу.
/// </summary>
public sealed class CountryRestrictionIpRequiredException()
	: CountryRestrictionException(
		"country_restriction_ip_required",
		"CountryRestrictionIpRequired",
		"Для перевірки доступу необхідно передати IP-адресу.",
		400);
