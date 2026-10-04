using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Exceptions;

/// <summary>
/// Базовий виняток модуля обмежень країн.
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
		resourceType ?? typeof(CountryRestrictionException));

/// <summary>
/// Для перевірки доступу не передано IP-адресу.
/// </summary>
public sealed class CountryRestrictionIpRequiredException()
	: CountryRestrictionException(
		"country_restriction_ip_required",
		"CountryRestrictionIpRequired",
		"Для перевірки доступу необхідно передати IP-адресу.")
{
}
