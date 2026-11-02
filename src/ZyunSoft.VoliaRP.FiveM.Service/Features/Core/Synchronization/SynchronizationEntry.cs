using System.Text.Json;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Synchronization;

/// <summary>Одна версія незалежної складової стану. Key стабільний між повторними спробами.</summary>
public sealed record SynchronizationEntry(string Key, string Kind, Guid CharacterId, long ObservedAtUnixMilliseconds, JsonElement Data);
