using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair.Exceptions;

/// <summary>
/// Базовий виняток параметра chest hair зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceChestHairSettingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceChestHairSettingException));

/// <summary>
/// Значення параметра chest hair зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceChestHairStyleInvalidException(string propertyName)
	: CharacterAppearanceChestHairSettingException(
		"character_appearance_chest_hair_style_invalid",
		"CharacterAppearanceChestHairStyleInvalid",
		"Стиль волосся на грудях є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
