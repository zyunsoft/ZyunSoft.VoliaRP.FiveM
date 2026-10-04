using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Exceptions;

/// <summary>
/// Базовий доменний виняток налаштувань зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceCustomizationException(
	string code,
	string messageKey,
	string defaultMessage)
	: DomainException(code, messageKey, defaultMessage, 404, typeof(CharacterAppearanceCustomizationException))
{
}

/// <summary>
/// Для персонажа не знайдено налаштування зовнішності.
/// </summary>
public sealed class CharacterAppearanceCustomizationNotFoundException()
	: CharacterAppearanceCustomizationException(
		"character_appearance_customization_not_found",
		"CharacterAppearanceCustomizationNotFound",
		"Налаштування зовнішності персонажа не знайдено.")
{
}
