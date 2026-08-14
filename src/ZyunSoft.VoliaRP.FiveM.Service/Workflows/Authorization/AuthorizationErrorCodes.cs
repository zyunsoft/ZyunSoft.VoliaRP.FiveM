namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

/// <summary>Стабільні публічні коди помилок authorization workflow.</summary>
public static class AuthorizationErrorCodes
{
	public const string Cancelled = "authorization_cancelled";
	public const string Expired = "authorization_expired";
	public const string IdentifierMismatch = "authorization_identifier_mismatch";
	public const string UserNotFound = "authorization_user_not_found";
	public const string IdentifiersNotLinked = "authorization_identifiers_not_linked";
}
