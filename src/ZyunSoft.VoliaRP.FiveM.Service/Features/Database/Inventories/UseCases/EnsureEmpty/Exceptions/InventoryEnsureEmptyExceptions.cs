using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.EnsureEmpty.Exceptions;

/// <summary>
/// Базовий виняток перевірки порожнього інвентаря.
/// </summary>
public abstract class InventoryEnsureEmptyException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400) : InventoryException(
	code,
	messageKey,
	defaultMessage,
	statusCode,
	typeof(InventoryEnsureEmptyException))
{
}

/// <summary>
/// Інвентарь містить один або більше предметів.
/// </summary>
public sealed class InventoryNotEmptyException : InventoryEnsureEmptyException
{
	public InventoryNotEmptyException()
		: base(
			"inventory_not_empty",
			"InventoryNotEmpty",
			"Інвентарь має бути порожнім.")
	{
	}
}
