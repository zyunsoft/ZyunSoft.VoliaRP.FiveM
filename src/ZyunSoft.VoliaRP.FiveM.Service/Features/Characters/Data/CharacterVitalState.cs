using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Фізичне HP відділене від технічного HP рушія й окремого запасу свідомості.</summary>
public sealed record CharacterVitalState
{
	public double HealthPercent { get; }
	public CharacterInjuryState InjuryState { get; }
	public bool IsKnocked => InjuryState.Phase is CharacterInjuryPhase.Knocked or CharacterInjuryPhase.Recovering;
	public static CharacterVitalState Healthy { get; } = new(100, new());

	public CharacterVitalState(double healthPercent, CharacterInjuryState? injuryState)
	{
		if (!double.IsFinite(healthPercent) || healthPercent < 0 || healthPercent > 100)
		{
			throw new CharacterHealthInvalidException();
		}

		HealthPercent = healthPercent;
		InjuryState = injuryState ?? new();
		InjuryState.Validate();
		if (IsKnocked && healthPercent > 1)
		{
			throw new CharacterHealthInvalidException();
		}
	}
}
