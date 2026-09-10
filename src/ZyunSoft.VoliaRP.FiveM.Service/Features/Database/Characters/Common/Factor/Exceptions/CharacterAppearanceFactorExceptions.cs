using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Common.Factor.Exceptions;

/// <summary>
/// Базовий виняток нормалізованого коефіцієнта зовнішності.
/// </summary>
public abstract class CharacterAppearanceFactorException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceFactorException));

/// <summary>
/// Коефіцієнт зовнішності не відповідає діапазону 0..1.
/// </summary>
public sealed class CharacterAppearanceFactorValueInvalidException(string propertyName)
	: CharacterAppearanceFactorException(
		"character_appearance_factor_value_invalid",
		"CharacterAppearanceFactorValueInvalid",
		"Коефіцієнт зовнішності має бути в діапазоні від 0 до 1.")
{
	public string PropertyName { get; } = propertyName;
}
