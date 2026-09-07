using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора визначення предмета.
/// </summary>
public abstract class ItemDefinitionIdException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : DomainException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(ItemDefinitionIdException));

/// <summary>
/// Виникає, коли ідентифікатор визначення предмета некоректний.
/// </summary>
public sealed class ItemDefinitionIdInvalidException()
	: ItemDefinitionIdException(
		"item_definition_id_invalid",
		"ItemDefinitionIdInvalid",
		"Ідентифікатор визначення предмета має бути більшим за нуль.");
