using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Models;

public partial record CharacterModel
{
	[JsonIgnore] public long InjuryVersion { get; init; }
	[JsonIgnore] public long InjurySequence { get; init; }
	[JsonIgnore] public CharacterInjuryPhase InjuryPhase { get; init; }
	[JsonIgnore] public Guid? InjuryLastDamageId { get; init; }
	[JsonIgnore] public long? InjuryLastDamageAt { get; init; }
	[JsonIgnore] public string? InjuryEpisodeId { get; init; }
	[JsonIgnore] public long? InjuryStartedAt { get; init; }
	[JsonIgnore] public long? InjuryDeadline { get; init; }
	[JsonIgnore] public long? InjuryHistoryFrom { get; init; }
	[JsonIgnore] public float? InjuryConsciousness { get; init; }
	[JsonIgnore] public Guid? InjuryInitialDamageId { get; init; }
	[JsonIgnore] public Guid? InjuryTerminalDamageId { get; init; }
	[JsonIgnore] public long? InjuryCompletedAt { get; init; }
	[JsonIgnore] public long? InjuryCareRetryAt { get; init; }
	[JsonIgnore] public CharacterRecoveryMode InjuryRecoveryMode { get; init; }
	[JsonIgnore] public double? InjuryRecoveryHealthPercent { get; init; }
	[JsonIgnore] public double? InjuryRecoveryX { get; init; }
	[JsonIgnore] public double? InjuryRecoveryY { get; init; }
	[JsonIgnore] public double? InjuryRecoveryZ { get; init; }
	[JsonIgnore] public double? InjuryRecoveryHeading { get; init; }

	public CharacterInjuryState InjuryState => new()
	{
		Version = InjuryVersion,
		Sequence = InjurySequence,
		Phase = InjuryPhase,
		LastDamageId = InjuryLastDamageId,
		LastDamageAt = InjuryLastDamageAt,
		EpisodeId = InjuryEpisodeId,
		StartedAt = InjuryStartedAt,
		Deadline = InjuryDeadline,
		HistoryFrom = InjuryHistoryFrom,
		Consciousness = InjuryConsciousness,
		InitialDamageId = InjuryInitialDamageId,
		TerminalDamageId = InjuryTerminalDamageId,
		CompletedAt = InjuryCompletedAt,
		CareRetryAt = InjuryCareRetryAt,
		RecoveryMode = InjuryRecoveryMode,
		RecoveryHealthPercent = InjuryRecoveryHealthPercent,
		RecoveryX = InjuryRecoveryX,
		RecoveryY = InjuryRecoveryY,
		RecoveryZ = InjuryRecoveryZ,
		RecoveryHeading = InjuryRecoveryHeading
	};

	private CharacterModel WithInjuryState(CharacterInjuryState state)
	{
		return this with
		{
			InjuryVersion = state.Version,
			InjurySequence = state.Sequence,
			InjuryPhase = state.Phase,
			InjuryLastDamageId = state.LastDamageId,
			InjuryLastDamageAt = state.LastDamageAt,
			InjuryEpisodeId = state.EpisodeId,
			InjuryStartedAt = state.StartedAt,
			InjuryDeadline = state.Deadline,
			InjuryHistoryFrom = state.HistoryFrom,
			InjuryConsciousness = state.Consciousness,
			InjuryInitialDamageId = state.InitialDamageId,
			InjuryTerminalDamageId = state.TerminalDamageId,
			InjuryCompletedAt = state.CompletedAt,
			InjuryCareRetryAt = state.CareRetryAt,
			InjuryRecoveryMode = state.RecoveryMode,
			InjuryRecoveryHealthPercent = state.RecoveryHealthPercent,
			InjuryRecoveryX = state.RecoveryX,
			InjuryRecoveryY = state.RecoveryY,
			InjuryRecoveryZ = state.RecoveryZ,
			InjuryRecoveryHeading = state.RecoveryHeading
		};
	}
}
