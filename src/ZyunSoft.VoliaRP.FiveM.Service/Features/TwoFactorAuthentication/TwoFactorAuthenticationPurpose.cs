namespace ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

/// <summary>Операція, для якої потрібне додаткове підтвердження користувача.</summary>
public enum TwoFactorAuthenticationPurpose
{
	ServerAuthorization = 1,
	CharacterDeletion = 2,
	FinancialTransaction = 3,
	AdministrativeAction = 4
}
