using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

/// <summary>
/// Базовий виняток фічі інвентаря.
/// </summary>
public abstract class InventoryException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null) : DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(InventoryException));

public sealed class InventoryRequiredException : InventoryException
{
	public InventoryRequiredException()
		: base("inventory_required", "InventoryRequired", "Інвентарь є обов'язковим.")
	{
	}
}

public sealed class InventoryDataRequiredException : InventoryException
{
	public InventoryDataRequiredException()
		: base("inventory_data_required", "InventoryDataRequired", "Дані інвентаря є обов'язковими.")
	{
	}
}

public sealed class InventoryWeightInvalidException : InventoryException
{
	public InventoryWeightInvalidException()
		: base("inventory_weight_invalid", "InventoryWeightInvalid", "Вага інвентаря не може бути від'ємною.")
	{
	}
}

public sealed class InventoryWeightLimitExceededException : InventoryException
{
	public InventoryWeightLimitExceededException()
		: base("inventory_weight_limit_exceeded", "InventoryWeightLimitExceeded", "Вага інвентаря перевищує допустимий ліміт.")
	{
	}
}

public sealed class InventorySlotUnavailableException : InventoryException
{
	public InventorySlotUnavailableException()
		: base("inventory_slot_unavailable", "InventorySlotUnavailable", "У інвентарі немає вільного слота.")
	{
	}
}

public sealed class InventorySlotOccupiedException : InventoryException
{
	public InventorySlotOccupiedException()
		: base(
			"inventory_slot_occupied",
			"InventorySlotOccupied",
			"Вказаний слот інвентаря вже зайнятий.")
	{
	}
}

public sealed class InventoryItemNotFoundException : InventoryException
{
	public InventoryItemNotFoundException()
		: base("inventory_item_not_found", "InventoryItemNotFound", "Предмет не знайдено в інвентарі.")
	{
	}
}

public sealed class InventoryNotEmptyException : InventoryException
{
	public InventoryNotEmptyException()
		: base(
			"inventory_not_empty",
			"InventoryNotEmpty",
			"Інвентарь має бути порожнім.")
	{
	}
}

public sealed class InventoryOwnerTypeInvalidException : InventoryException
{
	public InventoryOwnerTypeInvalidException()
		: base(
			"inventory_owner_type_invalid",
			"InventoryOwnerTypeInvalid",
			"Тип власника інвентаря має некоректне значення.")
	{
	}
}

public sealed class InventoryOwnerIdInvalidException : InventoryException
{
	public InventoryOwnerIdInvalidException()
		: base(
			"inventory_owner_id_invalid",
			"InventoryOwnerIdInvalid",
			"Ідентифікатор власника інвентаря має бути більшим за нуль.")
	{
	}
}

public sealed class InventoryTypeInvalidException : InventoryException
{
	public InventoryTypeInvalidException()
		: base(
			"inventory_type_invalid",
			"InventoryTypeInvalid",
			"Тип інвентаря має некоректне значення.")
	{
	}
}
