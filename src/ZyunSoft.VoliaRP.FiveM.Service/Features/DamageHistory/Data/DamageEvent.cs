namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

/// <summary>One immutable observation. Identifiers survive disconnects and reuse of game IDs.</summary>
public sealed record DamageEvent
{
	public Guid Id { get; init; }
	public Guid VictimId { get; init; }
	public Guid? AttackerId { get; init; }
	public string? VictimSession { get; init; }
	public string? AttackerSession { get; init; }
	public int VictimPlayerId { get; init; }
	public int? AttackerPlayerId { get; init; }
	public long At { get; init; }
	public long Order { get; init; }
	public DamageEventKind Kind { get; init; }
	public DamageCause Cause { get; init; }
	public string? CauseKey { get; init; }
	public float HealthDelta { get; init; }
	public float ArmourDelta { get; init; }
	public long? WeaponHash { get; init; }
	public int? Bone { get; init; }
	public DamageAttribution Attribution { get; init; }
	public DamageConfidence Confidence { get; init; }
	public DamageResolution Resolution { get; init; }
	public int Dimension { get; init; }
	public float X { get; init; }
	public float Y { get; init; }
	public float Z { get; init; }
	public float? AttackerX { get; init; }
	public float? AttackerY { get; init; }
	public float? AttackerZ { get; init; }
	public long? VehicleModel { get; init; }
	public int? VehicleNetworkId { get; init; }
	public string? SourceLabel { get; init; }
	public string? EpisodeId { get; init; }
	public DamageContributor[]? Contributors { get; init; }
	public Guid? RelatedDamageId { get; init; }
}
