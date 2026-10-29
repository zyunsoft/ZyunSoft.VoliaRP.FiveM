using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization.Exceptions;
public sealed class SynchronizationBatchInvalidException() : DomainException(
 "synchronization_batch_invalid", "SynchronizationBatchInvalid", "Некоректний пакет синхронізації.");
