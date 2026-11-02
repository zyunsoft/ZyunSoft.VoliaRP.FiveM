namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.Data;

/// <summary>Server-only investigation filters; the game gateway restricts player requests to their own character.</summary>
public sealed record DamageHistoryQuery
{
	public Guid? VictimId { get; init; }
	public Guid? AttackerId { get; init; }
	public int? PlayerId { get; init; }
	public string? SessionId { get; init; }
	public long From { get; init; }
	public long Until { get; init; }
	public int Limit { get; init; } = 64;
	public int Offset { get; init; }
	public DamageEventKind? Kind { get; init; }
	public bool CurrentLifeOnly { get; init; }
	public int? Dimension { get; init; }
	public float? X { get; init; }
	public float? Y { get; init; }
	public float? Z { get; init; }
	public float? Radius { get; init; }
}
