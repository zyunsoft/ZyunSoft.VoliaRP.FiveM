using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;

/// <summary>
/// Базовий доменний виняток модуля комплектів одягу.
/// </summary>
public abstract class OutfitException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: ClothingException(code, messageKey, defaultMessage, statusCode, typeof(OutfitException))
{
}

/// <summary>Назва комплекту одягу має некоректне значення.</summary>
public sealed class OutfitNameInvalidException()
	: OutfitException("outfit_name_invalid", "OutfitNameInvalid", "Назва outfit має містити від 1 до 64 символів.")
{
}

/// <summary>Комплект одягу не знайдено.</summary>
public sealed class OutfitNotFoundException()
	: OutfitException("outfit_not_found", "OutfitNotFound", "Комплект одягу не знайдено.", 404)
{
}

/// <summary>У збереженого предмета відсутні дані каталогу одягу.</summary>
public sealed class OutfitClothingItemDataNotFoundException()
	: OutfitException(
		"outfit_clothing_item_data_not_found",
		"OutfitClothingItemDataNotFound",
		"Не знайдено дані каталогу для предмета одягу.",
		500)
{
}

/// <summary>У вкладений інвентар outfit передано непідтримуваний тип одягу.</summary>
public sealed class OutfitClothingItemTypeInvalidException()
	: OutfitException(
		"outfit_clothing_item_type_invalid",
		"OutfitClothingItemTypeInvalid",
		"Тип предмета одягу не має слота у комплекті.")
{
}

/// <summary>Інвентар активного outfit містить некоректний набір предметів.</summary>
public sealed class OutfitInventoryInvalidException()
	: OutfitException(
		"outfit_inventory_invalid",
		"OutfitInventoryInvalid",
		"Інвентар outfit має містити не більше одного комплекту одягу.",
		409)
{
}
