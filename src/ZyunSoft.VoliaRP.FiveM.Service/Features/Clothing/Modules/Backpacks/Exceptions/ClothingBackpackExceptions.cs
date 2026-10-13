using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Exceptions;

/// <summary>Базовий доменний виняток підмодуля рюкзаків.</summary>
public abstract class ClothingBackpackException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: ClothingException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(ClothingBackpackException))
{
}

/// <summary>Визначення рюкзака або його поточний тип некоректні.</summary>
public sealed class ClothingBackpackDefinitionInvalidException()
	: ClothingBackpackException(
		"backpack_definition_invalid",
		"BackpackDefinitionInvalid",
		"Визначення рюкзака або його поточний тип некоректні.")
{
}

/// <summary>Для коду предмета не зареєстровано визначення рюкзака.</summary>
public sealed class ClothingBackpackDefinitionNotFoundException()
	: ClothingBackpackException(
		"backpack_definition_not_found",
		"BackpackDefinitionNotFound",
		"Для коду предмета не знайдено визначення рюкзака.",
		statusCode: 404)
{
}

/// <summary>Тип рюкзака вже має найбільшу доступну місткість.</summary>
public sealed class ClothingBackpackTypeUpgradeUnavailableException()
	: ClothingBackpackException(
		"backpack_type_upgrade_unavailable",
		"BackpackTypeUpgradeUnavailable",
		"Рюкзак уже має найбільшу доступну місткість.")
{
}

/// <summary>Тип рюкзака змінився паралельно з поточною операцією.</summary>
public sealed class ClothingBackpackTypeUpgradeConflictException()
	: ClothingBackpackException(
		"backpack_type_upgrade_conflict",
		"BackpackTypeUpgradeConflict",
		"Не вдалося змінити тип рюкзака, бо його стан уже оновлено.",
		statusCode: 409)
{
}
