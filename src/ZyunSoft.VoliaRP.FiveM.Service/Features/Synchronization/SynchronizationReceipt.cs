namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Synchronization;

/// <summary>Підтвердження конкретної версії після успішної транзакції.</summary>
public sealed record SynchronizationReceipt(string Key, long ObservedAtUnixMilliseconds);
