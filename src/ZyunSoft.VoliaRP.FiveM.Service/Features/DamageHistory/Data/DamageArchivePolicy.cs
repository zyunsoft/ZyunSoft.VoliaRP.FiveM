namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

/// <summary>Retain player-caused damage and episode outcomes for administrative review.</summary>
public static class DamageArchivePolicy
{
	public static readonly TimeSpan Retention = TimeSpan.FromDays(7);
	public static bool Includes(DamageEvent item) => item.Kind != DamageEventKind.Damage
		|| item.AttackerId is { } attacker && attacker != item.VictimId
		|| item.Contributors?.Any(source => source.CharacterId != item.VictimId) == true;
}
