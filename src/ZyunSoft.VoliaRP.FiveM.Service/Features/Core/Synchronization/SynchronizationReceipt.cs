namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;

/// <summary>Підтвердження конкретної версії після успішної транзакції.</summary>
public sealed record SynchronizationReceipt(string Key, long ObservedAtUnixMilliseconds);
