using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Exceptions;

/// <summary>
/// Базовий доменний виняток операцій outfit персонажа.
/// </summary>
public abstract class CharacterOutfitException(
	string code,
	string messageKey,
	string defaultMessage)
	: CharacterException(code, messageKey, defaultMessage, resourceType: typeof(CharacterOutfitException))
{
}

/// <summary>Переданий предмет не є outfit.</summary>
public sealed class CharacterOutfitItemTypeInvalidException()
	: CharacterOutfitException(
		"character_outfit_item_type_invalid",
		"CharacterOutfitItemTypeInvalid",
		"Предмет не є комплектом одягу.")
{
}
