using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Complexion.Exceptions;

/// <summary>
/// Базовий виняток параметра skin complexion зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSkinComplexionSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSkinComplexionSettingException));

/// <summary>
/// Значення параметра skin complexion зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSkinComplexionStyleInvalidException(string propertyName)
	: CharacterAppearanceSkinComplexionSettingException(
		"character_appearance_skin_complexion_style_invalid",
		"CharacterAppearanceSkinComplexionStyleInvalid",
		"Стиль complexion шкіри зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
