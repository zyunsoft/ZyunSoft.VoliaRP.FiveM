using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Exceptions;

/// <summary>
/// Базовий виняток модуля інвентарів персонажа.
/// </summary>
public abstract class CharacterInventoryException(
	string code,
	string messageKey,
	string defaultMessage)
	: DomainException(code, messageKey, defaultMessage, resourceType: typeof(CharacterInventoryException));

/// <summary>
/// Інвентар має належати персонажу.
/// </summary>
public sealed class CharacterInventoryOwnerMismatchException()
	: CharacterInventoryException(
		"character_inventory_owner_mismatch",
		"CharacterInventoryOwnerMismatch",
		"Власником інвентаря має бути персонаж.");

/// <summary>
/// Тип інвентаря зовнішності персонажа не збігається.
/// </summary>
public sealed class CharacterAppearanceInventoryTypeMismatchException()
	: CharacterInventoryException(
		"character_appearance_inventory_type_mismatch",
		"CharacterAppearanceInventoryTypeMismatch",
		"Тип інвентаря зовнішності персонажа не збігається.");
