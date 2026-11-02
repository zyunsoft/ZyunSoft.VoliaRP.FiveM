namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

/// <summary>Distinct source evidence when a short measurement contains multiple hits.</summary>
public sealed record DamageContributor(Guid CharacterId, int PlayerId, string? SessionId, long? WeaponHash, long At, float? X, float? Y, float? Z);
