using Microsoft.AspNetCore.Authentication;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi.Extensions;

/// <summary>
/// Реєструє авторизацію запитів від FiveM-сервера.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static AuthenticationBuilder AddServiceApiAuthentication(
		this AuthenticationBuilder authenticationBuilder,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(authenticationBuilder);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = authenticationBuilder.Services.AddOptions<ServiceApiAuthenticationOptions>()
			.Configure(options => options.AccessToken = configuration.GetRequiredString(
				ServiceApiAuthenticationOptions.AccessTokenConfigurationKey));

		return authenticationBuilder.AddScheme<AuthenticationSchemeOptions, ServiceApiAuthenticationHandler>(
			ServiceApiAuthenticationDefaults.SchemeName,
			_ => { });
	}
}
