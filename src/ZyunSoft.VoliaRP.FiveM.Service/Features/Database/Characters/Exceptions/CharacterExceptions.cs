using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Exceptions;

/// <summary>
/// Базовий виняток фічі персонажів.
/// </summary>
public abstract class CharacterException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(CharacterException));

/// <summary>
/// Персонажа не знайдено.
/// </summary>
public sealed class CharacterRequiredException : CharacterException
{
	public CharacterRequiredException()
		: base(
			"character_required",
			"CharacterRequired",
			"Персонажа не знайдено.",
			404)
	{
	}
}
