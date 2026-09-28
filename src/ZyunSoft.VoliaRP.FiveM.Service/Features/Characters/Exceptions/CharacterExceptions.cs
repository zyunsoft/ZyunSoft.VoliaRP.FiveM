using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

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

/// <summary>
/// Стать персонажа можна змінювати лише під час його створення.
/// </summary>
public sealed class CharacterGenderChangeNotAllowedException : CharacterException
{
	public CharacterGenderChangeNotAllowedException()
		: base(
			"character_gender_change_not_allowed",
			"CharacterGenderChangeNotAllowed",
			"Стать персонажа можна змінювати лише під час його створення.")
	{
	}
}

/// <summary>
/// Позиція персонажа має некоректне значення.
/// </summary>
public sealed class CharacterPositionInvalidException : CharacterException
{
	public CharacterPositionInvalidException()
		: base(
			"character_position_invalid",
			"CharacterPositionInvalid",
			"Позиція персонажа має некоректне значення.")
	{
	}
}

public sealed class CharacterInventoryTransferNotAllowedException : CharacterException
{
	public CharacterInventoryTransferNotAllowedException()
		: base(
			"character_inventory_transfer_not_allowed",
			"CharacterInventoryTransferNotAllowed",
			"Персонажа не можна переносити в інший інвентар.")
	{
	}
}

/// <summary>
/// Предмет не може представляти персонажа.
/// </summary>
public sealed class CharacterItemInvalidException : CharacterException
{
	public CharacterItemInvalidException()
		: base(
			"character_item_invalid",
			"CharacterItemInvalid",
			"Предмет персонажа має некоректний тип або кількість.")
	{
	}
}
