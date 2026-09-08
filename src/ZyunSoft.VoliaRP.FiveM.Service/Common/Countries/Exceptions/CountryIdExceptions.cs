using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Countries.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора країни.
/// </summary>
public abstract class CountryIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(CountryIdException));

/// <summary>
/// Виникає, коли ідентифікатор країни не є додатним.
/// </summary>
public sealed class CountryIdInvalidException()
	: CountryIdException(
		"country_id_invalid",
		"CountryIdInvalid",
		"Ідентифікатор країни має бути більшим за нуль.");
