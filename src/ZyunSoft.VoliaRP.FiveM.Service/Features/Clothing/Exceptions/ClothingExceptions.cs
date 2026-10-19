using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

/// <summary>Базовий доменний виняток фічі одягу.</summary>
public abstract class ClothingException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(ClothingException))
{
}

/// <summary>Тип одягу не підтримується.</summary>
public sealed class ClothingTypeInvalidException()
	: ClothingException(
		"clothing_type_invalid",
		"ClothingTypeInvalid",
		"Тип одягу не підтримується.")
{
}

/// <summary>Стать одягу не підтримується.</summary>
public sealed class ClothingGenderInvalidException()
	: ClothingException(
		"clothing_gender_invalid",
		"ClothingGenderInvalid",
		"Стать одягу не підтримується.")
{
}

/// <summary>Для коду предмета не зареєстровано визначення одягу.</summary>
public sealed class ClothingDefinitionNotFoundException()
	: ClothingException(
		"clothing_item_definition_not_found",
		"ClothingItemDefinitionNotFound",
		"Для коду предмета не знайдено визначення одягу.",
		statusCode: 404)
{
}
