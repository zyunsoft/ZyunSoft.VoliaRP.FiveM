using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Exceptions;

/// <summary>
/// Базовий виняток параметра skin complexion зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingSkinComplexionException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingSkinComplexionException));

/// <summary>
/// Значення параметра skin complexion зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSettingSkinComplexionStyleInvalidException(string propertyName)
	: CharacterAppearanceSettingSkinComplexionException(
		"character_appearance_skin_complexion_style_invalid",
		"CharacterAppearanceSettingSkinComplexionStyleInvalid",
		"Стиль complexion шкіри зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
