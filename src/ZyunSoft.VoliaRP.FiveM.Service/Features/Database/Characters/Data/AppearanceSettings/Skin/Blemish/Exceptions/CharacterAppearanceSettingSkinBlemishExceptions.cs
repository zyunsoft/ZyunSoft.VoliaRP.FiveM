using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.Skin.Blemish.Exceptions;

/// <summary>
/// Базовий виняток параметра skin blemish зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingSkinBlemishException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingSkinBlemishException));

/// <summary>
/// Значення параметра skin blemish зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSettingSkinBlemishStyleInvalidException(string propertyName)
	: CharacterAppearanceSettingSkinBlemishException(
		"character_appearance_skin_blemish_style_invalid",
		"CharacterAppearanceSettingSkinBlemishStyleInvalid",
		"Стиль шкірних blemish зовнішності персонажа є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
