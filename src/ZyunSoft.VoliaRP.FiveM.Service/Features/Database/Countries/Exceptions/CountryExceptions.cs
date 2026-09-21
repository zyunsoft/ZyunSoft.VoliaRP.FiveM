using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Exceptions;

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
