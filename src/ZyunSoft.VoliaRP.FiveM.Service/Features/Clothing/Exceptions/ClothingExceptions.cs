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

/// <summary>Для коду предмета не зареєстровано визначення одягу.</summary>
public sealed class ClothingItemDefinitionNotFoundException()
	: ClothingException(
		"clothing_item_definition_not_found",
		"ClothingItemDefinitionNotFound",
		"Для коду предмета не знайдено визначення одягу.",
		statusCode: 404)
{
}

/// <summary>Визначення рюкзака має некоректну початкову місткість або шаблон.</summary>
public sealed class BackpackDefinitionInvalidException()
	: ClothingException(
		"backpack_definition_invalid",
		"BackpackDefinitionInvalid",
		"Визначення рюкзака має некоректні параметри.")
{
}

/// <summary>Для коду предмета не зареєстровано визначення рюкзака.</summary>
public sealed class BackpackDefinitionNotFoundException()
	: ClothingException(
		"backpack_definition_not_found",
		"BackpackDefinitionNotFound",
		"Для коду предмета не знайдено визначення рюкзака.",
		statusCode: 404)
{
}

/// <summary>Визначення розширення рюкзака має некоректний перехід місткості.</summary>
public sealed class BackpackExpansionDefinitionInvalidException()
	: ClothingException(
		"backpack_expansion_definition_invalid",
		"BackpackExpansionDefinitionInvalid",
		"Визначення розширення рюкзака має некоректні параметри.")
{
}

/// <summary>Для коду предмета не зареєстровано визначення розширення рюкзака.</summary>
public sealed class BackpackExpansionDefinitionNotFoundException()
	: ClothingException(
		"backpack_expansion_definition_not_found",
		"BackpackExpansionDefinitionNotFound",
		"Для коду предмета не знайдено визначення розширення рюкзака.",
		statusCode: 404)
{
}

/// <summary>Розширення неможливо зняти, поки зайняті додаткові слоти або перевищена базова вага.</summary>
public sealed class BackpackExpansionCannotBeRemovedException()
	: ClothingException(
		"backpack_expansion_cannot_be_removed",
		"BackpackExpansionCannotBeRemoved",
		"Спочатку звільніть додаткові слоти та зменште вагу рюкзака, щоб зняти розширення.")
{
}

/// <summary>Назва аутфіта порожня або задовга.</summary>
public sealed class ClothingOutfitNameInvalidException()
	: ClothingException(
		"outfit_name_invalid",
		"OutfitNameInvalid",
		"Назва аутфіта має містити від 1 до 64 символів.")
{
}
