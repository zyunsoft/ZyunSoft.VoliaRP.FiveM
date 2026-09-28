using Microsoft.AspNetCore.Authentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi.Extensions;

/// <summary>
/// Реєструє авторизацію запитів від FiveM-сервера.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static AuthenticationBuilder AddServiceApi(
		this AuthenticationBuilder authenticationBuilder,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(authenticationBuilder);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = authenticationBuilder.Services.AddOptions<ServiceApiAuthenticationOptions>()
			.Bind(configuration.GetSection(ServiceApiAuthenticationOptions.SectionName))
			.Validate(
				options => !string.IsNullOrWhiteSpace(options.AccessToken),
				$"Налаштування '{ServiceApiAuthenticationOptions.AccessTokenConfigurationKey}' не може бути порожнім.")
			.ValidateOnStart();

		return authenticationBuilder.AddScheme<AuthenticationSchemeOptions, ServiceApiAuthenticationHandler>(
			ServiceApiAuthenticationDefaults.SchemeName,
			_ => { });
	}
}
