namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

/// <summary>
/// Базовий доменний виняток параметрів зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: CharacterException(
		code,
		messageKey,
		defaultMessage,
		statusCode)
{
}

/// <summary>
/// Значення компонента зовнішності має неприпустимий формат або діапазон.
/// </summary>
public sealed class CharacterAppearanceValueInvalidException()
	: CharacterAppearanceException(
		"character_appearance_value_invalid",
		"CharacterAppearanceValueInvalid",
		"Значення компонента зовнішності є некоректним.")
{
}

/// <summary>
/// Таке татуювання вже встановлене на персонажі.
/// </summary>
public sealed class CharacterAppearanceTattooAlreadyAddedException()
	: CharacterAppearanceException(
		"character_appearance_tattoo_already_added",
		"CharacterAppearanceTattooAlreadyAdded",
		"Це татуювання вже встановлене на персонажі.")
{
}

/// <summary>
/// Варіант каталогу зовнішності має некоректні дані.
/// </summary>
public sealed class CharacterAppearanceCatalogOptionInvalidException()
	: CharacterAppearanceException(
		"character_appearance_catalog_option_invalid",
		"CharacterAppearanceCatalogOptionInvalid",
		"Варіант каталогу зовнішності має некоректні дані.")
{
}

/// <summary>
/// Коефіцієнт параметра зовнішності виходить за межі від нуля до одиниці.
/// </summary>
public sealed class CharacterAppearanceFactorInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_factor_invalid",
		"CharacterAppearanceFactorInvalid",
		"Коефіцієнт зовнішності має бути в діапазоні від 0 до 1.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення риси обличчя виходить за межі від мінус одиниці до одиниці.
/// </summary>
public sealed class CharacterAppearanceFaceFeatureValueInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_face_feature_value_invalid",
		"CharacterAppearanceFaceFeatureValueInvalid",
		"Значення параметра обличчя має бути в діапазоні від -1 до 1.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Код походження для змішування обличчя відсутній серед значень GTA V.
/// </summary>
public sealed class CharacterAppearanceHeritageInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_heritage_invalid",
		"CharacterAppearanceHeritageInvalid",
		"Значення походження head blend є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю волосся на грудях не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingChestHairStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_chest_hair_style_invalid",
		"CharacterAppearanceSettingChestHairStyleInvalid",
		"Стиль волосся на грудях є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення кольору очей не належить до підтримуваної палітри.
/// </summary>
public sealed class CharacterAppearanceSettingEyeColorValueInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_eye_color_setting_value_invalid",
		"CharacterAppearanceSettingEyeColorValueInvalid",
		"Значення налаштування кольору очей є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю родимок і веснянок не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinMoleStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_mole_style_invalid",
		"CharacterAppearanceSettingSkinMoleStyleInvalid",
		"Стиль родимок і веснянок зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю старіння шкіри не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinAgeingStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_ageing_style_invalid",
		"CharacterAppearanceSettingSkinAgeingStyleInvalid",
		"Стиль старіння шкіри зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю шкірних дефектів не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinBlemishStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_blemish_style_invalid",
		"CharacterAppearanceSettingSkinBlemishStyleInvalid",
		"Стиль шкірних blemish зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю дефектів шкіри тіла не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinBodyBlemishStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_body_blemish_style_invalid",
		"CharacterAppearanceSettingSkinBodyBlemishStyleInvalid",
		"Стиль body blemish зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю complexion шкіри не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinComplexionStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_complexion_style_invalid",
		"CharacterAppearanceSettingSkinComplexionStyleInvalid",
		"Стиль complexion шкіри зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}

/// <summary>
/// Значення стилю пошкодження шкіри сонцем не підтримується.
/// </summary>
public sealed class CharacterAppearanceSettingSkinSunDamageStyleInvalidException(string propertyName)
	: CharacterAppearanceException(
		"character_appearance_skin_sun_damage_style_invalid",
		"CharacterAppearanceSettingSkinSunDamageStyleInvalid",
		"Стиль пошкодження шкіри сонцем зовнішності персонажа є некоректним.")
{
	/// <summary>Назва властивості з некоректним значенням.</summary>
	public string PropertyName { get; } = propertyName;
}
