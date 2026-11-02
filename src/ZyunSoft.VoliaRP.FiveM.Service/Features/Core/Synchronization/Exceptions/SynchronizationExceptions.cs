using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization.Exceptions;

public abstract class SynchronizationException(
	string code, string messageKey, string defaultMessage, int statusCode = 400, Exception? innerException = null)
	: DomainException(code, messageKey, defaultMessage, statusCode, typeof(SynchronizationException), innerException)
{
}

public sealed class SynchronizationBatchInvalidException(Exception? innerException = null)
	: SynchronizationException("synchronization_batch_invalid", "SynchronizationBatchInvalid", "Некоректний пакет синхронізації.", 400, innerException)
{
}

