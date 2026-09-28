namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

/// <summary>
/// Налаштування авторизації для запитів від FiveM сервера.
/// </summary>
internal sealed class ServiceApiAuthenticationOptions
{
	internal const string SectionName = "Service";
	internal const string AccessTokenConfigurationKey = "Service:AccessToken";

	public string AccessToken { get; set; } = string.Empty;
}
