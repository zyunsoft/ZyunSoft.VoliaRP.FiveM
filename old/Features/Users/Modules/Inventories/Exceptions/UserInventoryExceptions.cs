using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Exceptions;

/// <summary>
/// Базовий виняток модуля інвентарів користувача.
/// </summary>
public abstract class UserInventoryException(
	string code,
	string messageKey,
	string defaultMessage)
	: UserException(code, messageKey, defaultMessage, resourceType: typeof(UserInventoryException));

/// <summary>
/// Інвентар має належати користувачу.
/// </summary>
public sealed class UserInventoryOwnerMismatchException()
	: UserInventoryException(
		"user_inventory_owner_mismatch",
		"UserInventoryOwnerMismatch",
		"Власником інвентаря має бути користувач.");

/// <summary>
/// Тип основного інвентаря користувача не збігається.
/// </summary>
public sealed class UserPrimaryInventoryTypeMismatchException()
	: UserInventoryException(
		"user_primary_inventory_type_mismatch",
		"UserPrimaryInventoryTypeMismatch",
		"Тип основного інвентаря користувача не збігається.");
