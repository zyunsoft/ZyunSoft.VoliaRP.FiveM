namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Постійні числові коди поточного стану ушкоджень.</summary>
public enum CharacterInjuryPhase : short
{
	Healthy = 0,
	Knocked = 1,
	Recovering = 2,
	RecoveryReport = 3
}

public enum CharacterRecoveryMode : short
{
	None = 0,
	Damage = 1,
	Surrender = 2,
	Timeout = 3,
	FirstAid = 4,
	Administrative = 5
}
