using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.ChestHair.Exceptions;

/// <summary>
/// Базовий виняток параметра chest hair зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingChestHairException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingChestHairException));

/// <summary>
/// Значення параметра chest hair зовнішності персонажа не відповідає обмеженням.
/// </summary>
public sealed class CharacterAppearanceSettingChestHairStyleInvalidException(string propertyName)
	: CharacterAppearanceSettingChestHairException(
		"character_appearance_chest_hair_style_invalid",
		"CharacterAppearanceSettingChestHairStyleInvalid",
		"Стиль волосся на грудях є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
