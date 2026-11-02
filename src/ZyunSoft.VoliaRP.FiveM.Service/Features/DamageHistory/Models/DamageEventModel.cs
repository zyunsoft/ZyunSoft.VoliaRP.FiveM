using ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Models;

public sealed record DamageEventModel
{
	public required DamageEvent Event { get; init; }
	public DamageActorModel? Attacker { get; init; }
}
public sealed record DamageActorModel(Guid CharacterId, int PublicId, string? FirstName, string? LastName, short? Gender);
