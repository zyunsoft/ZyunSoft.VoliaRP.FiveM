using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Exceptions;

/// <summary>
/// Базовий виняток походження head blend зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceSettingHeadBlendHeritageException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceSettingHeadBlendHeritageException));

/// <summary>
/// Значення походження head blend не існує в GTA V.
/// </summary>
public sealed class CharacterAppearanceSettingHeadBlendHeritageInvalidException(string propertyName)
	: CharacterAppearanceSettingHeadBlendHeritageException(
		"character_appearance_head_blend_heritage_invalid",
		"CharacterAppearanceSettingHeadBlendHeritageInvalid",
		"Значення походження head blend є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
