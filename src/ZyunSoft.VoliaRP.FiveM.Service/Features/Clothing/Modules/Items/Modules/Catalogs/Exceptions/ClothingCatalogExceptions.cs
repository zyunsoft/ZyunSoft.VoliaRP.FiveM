using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

/// <summary>
/// Базовий доменний виняток каталогу одягу.
/// </summary>
public abstract class ClothingCatalogException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: ClothingItemsException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(ClothingCatalogException))
{
}

/// <summary>
/// Опис одягу або GTA-індекси некоректні для категорії.
/// </summary>
public sealed class ClothingCatalogOptionInvalidException()
	: ClothingCatalogException(
		"clothing_catalog_option_invalid",
		"ClothingCatalogOptionInvalid",
		"Опис одягу має некоректні дані для вибраної категорії.")
{
}

/// <summary>
/// Запис каталогу одягу не знайдено або він вимкнений.
/// </summary>
public sealed class ClothingCatalogOptionNotFoundException()
	: ClothingCatalogException(
		"clothing_catalog_option_not_found",
		"ClothingCatalogOptionNotFound",
		"Запис каталогу одягу не знайдено.",
		404)
{
}

/// <summary>
/// Вибрана варіація відсутня у записі каталогу.
/// </summary>
public sealed class ClothingCatalogVariationNotFoundException()
	: ClothingCatalogException(
		"clothing_catalog_variation_not_found",
		"ClothingCatalogVariationNotFound",
		"Варіацію предмета одягу не знайдено в каталозі.")
{
}
