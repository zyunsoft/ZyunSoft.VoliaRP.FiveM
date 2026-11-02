using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Поточний стан без історії: посилання на факти, запас свідомості та незмінні дедлайни.</summary>
[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed record CharacterInjuryState
{
	[JsonRequired] public long Version { get; init; }
	[JsonRequired] public long Sequence { get; init; }
	[JsonRequired] public CharacterInjuryPhase Phase { get; init; }
	public Guid? LastDamageId { get; init; }
	public long? LastDamageAt { get; init; }
	public string? EpisodeId { get; init; }
	public long? StartedAt { get; init; }
	public long? Deadline { get; init; }
	public long? HistoryFrom { get; init; }
	public float? Consciousness { get; init; }
	public Guid? InitialDamageId { get; init; }
	public Guid? TerminalDamageId { get; init; }
	public long? CompletedAt { get; init; }
	public long? CareRetryAt { get; init; }
	public CharacterRecoveryMode RecoveryMode { get; init; }
	public double? RecoveryHealthPercent { get; init; }
	public double? RecoveryX { get; init; }
	public double? RecoveryY { get; init; }
	public double? RecoveryZ { get; init; }
	public double? RecoveryHeading { get; init; }

	public void Validate()
	{
		if (Version < 0 || Sequence < 0 || !Enum.IsDefined(Phase) || !Enum.IsDefined(RecoveryMode)
			|| LastDamageId == Guid.Empty || InitialDamageId == Guid.Empty || TerminalDamageId == Guid.Empty
			|| (LastDamageId is null) != (LastDamageAt is null) || LastDamageAt is <= 0)
		{
			throw new CharacterInjuryStateInvalidException();
		}

		var hasRecoveryPosition = RecoveryX is not null;
		if (hasRecoveryPosition != (RecoveryY is not null) || hasRecoveryPosition != (RecoveryZ is not null)
			|| hasRecoveryPosition != (RecoveryHeading is not null)
			|| (RecoveryX is { } x && (!double.IsFinite(x) || Math.Abs(x) > 20000))
			|| (RecoveryY is { } y && (!double.IsFinite(y) || Math.Abs(y) > 20000))
			|| (RecoveryZ is { } z && (!double.IsFinite(z) || Math.Abs(z) > 3000))
			|| (RecoveryHeading is { } heading && (!double.IsFinite(heading) || heading < 0 || heading >= 360)))
		{
			throw new CharacterRecoveryPositionInvalidException();
		}

		if (Phase == CharacterInjuryPhase.Healthy)
		{
			if (EpisodeId is not null || StartedAt is not null || Deadline is not null || HistoryFrom is not null
				|| Consciousness is not null || InitialDamageId is not null || TerminalDamageId is not null
				|| CompletedAt is not null || CareRetryAt is not null || RecoveryMode != CharacterRecoveryMode.None
				|| RecoveryHealthPercent is not null || hasRecoveryPosition)
			{
				throw new CharacterInjuryStateInvalidException();
			}

			return;
		}

		if (string.IsNullOrWhiteSpace(EpisodeId) || EpisodeId.Length > 96 || StartedAt is null or <= 0
			|| Deadline is null || Deadline < StartedAt || HistoryFrom is null or <= 0 || HistoryFrom > StartedAt
			|| Consciousness is not { } consciousness || !float.IsFinite(consciousness) || consciousness < 0 || consciousness > 100
			|| InitialDamageId is null || (CareRetryAt is { } retry && retry < StartedAt))
		{
			throw new CharacterKnockStateInvalidException();
		}

		if (Phase == CharacterInjuryPhase.Knocked)
		{
			if (RecoveryMode != CharacterRecoveryMode.None || CompletedAt is not null || RecoveryHealthPercent is not null || hasRecoveryPosition)
			{
				throw new CharacterRecoveryStateInvalidException();
			}

			return;
		}

		if (RecoveryMode == CharacterRecoveryMode.None || CompletedAt is null || CompletedAt < StartedAt
			|| RecoveryHealthPercent is not { } health || !double.IsFinite(health) || health <= 0 || health > 100
			|| (RecoveryMode is CharacterRecoveryMode.Damage or CharacterRecoveryMode.Surrender or CharacterRecoveryMode.Timeout && !hasRecoveryPosition))
		{
			throw new CharacterRecoveryStateInvalidException();
		}
	}
}
