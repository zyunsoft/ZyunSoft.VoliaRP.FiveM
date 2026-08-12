namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.IdentityEvents;

/// <summary>
/// Налаштування автентифікації callback-ів Identity.
/// </summary>
internal sealed class IdentityEventsAuthenticationOptions
{
	internal const string AccessTokenConfigurationKey = "IdentityEvents:AccessToken";

	public string AccessToken { get; set; } = string.Empty;
}
