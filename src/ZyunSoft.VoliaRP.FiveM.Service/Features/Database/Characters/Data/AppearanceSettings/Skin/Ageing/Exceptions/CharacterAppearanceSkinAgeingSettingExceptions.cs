using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Ageing.Exceptions;

/// <summary>
/// Базовий виняток параметра skin ageing зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSkinAgeingSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSkinAgeingSettingException));

/// <summary>
/// Значення параметра skin ageing зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSkinAgeingStyleInvalidException(string propertyName)
	: CharacterAppearanceSkinAgeingSettingException(
		"character_appearance_skin_ageing_style_invalid",
		"CharacterAppearanceSkinAgeingStyleInvalid",
		"Стиль старіння шкіри зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
