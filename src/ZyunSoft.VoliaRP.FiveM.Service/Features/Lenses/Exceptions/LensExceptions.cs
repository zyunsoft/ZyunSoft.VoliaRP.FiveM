using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Exceptions;

/// <summary>Базовий доменний виняток фічі лінз.</summary>
public abstract class LensException(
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
		resourceType ?? typeof(LensException))
{
}

/// <summary>Визначення лінзи з указаним кодом не знайдено.</summary>
public sealed class LensDefinitionNotFoundException()
	: LensException(
		"lens_definition_not_found",
		"LensDefinitionNotFound",
		"Визначення лінзи не знайдено.",
		404)
{
}

/// <summary>Дата завершення дії лінзи має бути пізнішою за поточний час.</summary>
public sealed class LensExpirationInvalidException()
	: LensException(
		"lens_expiration_invalid",
		"LensExpirationInvalid",
		"Термін дії лінзи має завершуватися в майбутньому.")
{
}
