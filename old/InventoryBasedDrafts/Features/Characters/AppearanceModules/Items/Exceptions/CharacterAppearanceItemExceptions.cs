using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Exceptions;

/// <summary>
/// Базовий доменний виняток предметів зовнішності персонажа.
/// </summary>
public abstract class CharacterAppearanceItemException(
	string code,
	string messageKey,
	string defaultMessage)
	: DomainException(code, messageKey, defaultMessage, 400, typeof(CharacterAppearanceItemException))
{
}

/// <summary>
/// Значення предмета зовнішності не відповідає допустимим межам.
/// </summary>
public sealed class CharacterAppearanceItemValueInvalidException()
	: CharacterAppearanceItemException(
		"character_appearance_item_value_invalid",
		"CharacterAppearanceItemValueInvalid",
		"Значення предмета зовнішності некоректне.")
{
}

/// <summary>
/// Тип предмета не відповідає його даним зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemDataTypeInvalidException()
	: CharacterAppearanceItemException(
		"character_appearance_item_data_type_invalid",
		"CharacterAppearanceItemDataTypeInvalid",
		"Дані зовнішності не відповідають типу предмета.")
{
}

/// <summary>
/// Дані предмета зовнішності відсутні.
/// </summary>
public sealed class CharacterAppearanceItemDataRequiredException()
	: CharacterAppearanceItemException(
		"character_appearance_item_data_required",
		"CharacterAppearanceItemDataRequired",
		"Дані предмета зовнішності є обов’язковими.")
{
}

/// <summary>
/// Активний предмет не має номера слота зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemSlotRequiredException()
	: CharacterAppearanceItemException(
		"character_appearance_item_slot_required",
		"CharacterAppearanceItemSlotRequired",
		"Для активного предмета зовнішності потрібно вказати слот.")
{
}

/// <summary>
/// Предмет не перебуває в очікуваному інвентарі цього персонажа.
/// </summary>
public sealed class CharacterAppearanceItemInventoryLocationInvalidException()
	: CharacterAppearanceItemException(
		"character_appearance_item_inventory_location_invalid",
		"CharacterAppearanceItemInventoryLocationInvalid",
		"Предмет зовнішності не перебуває у відповідному інвентарі цього персонажа.")
{
}
