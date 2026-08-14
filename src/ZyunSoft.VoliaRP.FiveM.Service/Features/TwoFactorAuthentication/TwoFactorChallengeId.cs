namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

/// <summary>Ідентифікатор одноразового 2FA challenge.</summary>
public readonly record struct TwoFactorChallengeId(Guid Value)
{
	/// <inheritdoc />
	public override string ToString()
	{
		return Value.ToString("D");
	}
}
