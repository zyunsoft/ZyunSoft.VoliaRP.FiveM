using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventory.Exceptions;

/// <summary>
/// Базовий доменний виняток модуля інвентаря персонажа.
/// </summary>
public abstract class CharacterInventoryException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: CharacterException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(CharacterInventoryException))
{
}
