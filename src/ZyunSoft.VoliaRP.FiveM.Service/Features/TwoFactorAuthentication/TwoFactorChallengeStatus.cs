namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

/// <summary>Стан одноразового 2FA challenge.</summary>
public enum TwoFactorChallengeStatus
{
	Pending = 0,
	Verifying = 1,
	Verified = 2,
	Consumed = 3,
	Locked = 4
}
