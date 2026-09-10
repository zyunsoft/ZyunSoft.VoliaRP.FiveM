using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings.HeadBlend.Exceptions;

/// <summary>
/// Базовий виняток походження head blend зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceHeadBlendHeritageException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterAppearanceHeadBlendHeritageException));

/// <summary>
/// Значення походження head blend не існує в GTA V.
/// </summary>
public sealed class CharacterAppearanceHeadBlendHeritageInvalidException(string propertyName)
	: CharacterAppearanceHeadBlendHeritageException(
		"character_appearance_head_blend_heritage_invalid",
		"CharacterAppearanceHeadBlendHeritageInvalid",
		"Значення походження head blend є некоректним.")
{
	public string PropertyName { get; } = propertyName;
}
