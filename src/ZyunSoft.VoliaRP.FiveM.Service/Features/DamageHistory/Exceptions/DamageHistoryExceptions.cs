using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Exceptions;

public abstract class DamageHistoryException(
	string code, string messageKey, string defaultMessage, int statusCode = 400, Exception? innerException = null)
	: DomainException(code, messageKey, defaultMessage, statusCode, typeof(DamageHistoryException), innerException)
{
}

public sealed class DamageHistorySearchInvalidException(Exception? innerException = null)
	: DamageHistoryException("damage_history_search_invalid", "DamageHistorySearchInvalid", "Некоректні параметри пошуку ушкоджень.", 400, innerException)
{
}

public sealed class DamageHistoryEventInvalidException(Exception? innerException = null)
	: DamageHistoryException("damage_history_event_invalid", "DamageHistoryEventInvalid", "Некоректні дані події ушкодження.", 400, innerException)
{
}

public sealed class DamageHistoryEventConflictException(Exception? innerException = null)
	: DamageHistoryException("damage_history_event_conflict", "DamageHistoryEventConflict", "Ідентифікатор ушкодження вже використано для іншої події.", 409, innerException)
{
}

public sealed class DamageHistoryStorageInvalidException(Exception? innerException = null)
	: DamageHistoryException("damage_history_storage_invalid", "DamageHistoryStorageInvalid", "Не вдалося прочитати збережену подію ушкодження.", 500, innerException)
{
}

