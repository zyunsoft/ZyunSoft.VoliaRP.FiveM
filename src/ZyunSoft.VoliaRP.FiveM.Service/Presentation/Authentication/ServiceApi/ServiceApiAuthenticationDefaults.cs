namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

/// <summary>
/// Містить константи server API authentication.
/// </summary>
internal static class ServiceApiAuthenticationDefaults
{
	internal const string SchemeName = "ServiceApiBearer";

	internal const string UserIdHeaderName = "X-User-Id";

	internal const string CharacterIdHeaderName = "X-Character-Id";

	internal const string UserIdClaimType = "fivem-user-id";

	internal const string CharacterIdClaimType = "fivem-character-id";
}
