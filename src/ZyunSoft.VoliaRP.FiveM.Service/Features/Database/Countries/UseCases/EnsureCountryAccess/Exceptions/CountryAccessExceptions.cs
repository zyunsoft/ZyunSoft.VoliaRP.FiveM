using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Exceptions;

/// <summary>
/// Базовий виняток перевірки доступу за країною.
/// </summary>
public abstract class CountryAccessException(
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
		resourceType ?? typeof(CountryAccessException));

/// <summary>
/// Доступ для країни обмежений.
/// </summary>
public sealed class CountryAccessDeniedException(
	string? countryCode = null,
	string? reason = null)
	: CountryAccessException(
		"country_access_denied",
		"CountryAccessDenied",
		"Доступ до сервера з вашого регіону обмежений.",
		403)
{
	public string? CountryCode { get; } = countryCode;

	public string? Reason { get; } = reason;
}
