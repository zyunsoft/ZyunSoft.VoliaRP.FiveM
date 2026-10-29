namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

public sealed record CharacterVitalsUpdate(Guid CharacterId, long ObservedAt, CharacterVitalState State);
public sealed record CharacterSessionUpdate(Guid CharacterId, string SessionId, string ServerId, int PlayerId, long StartedAt, long LastSeenAt, long? EndedAt);
