using Microsoft.AspNetCore.Authentication;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.IdentityEvents.Extensions;

/// <summary>
/// Реєструє авторизацію callback-подій від Identity.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static AuthenticationBuilder AddIdentityEventsAuthentication(
		this AuthenticationBuilder authenticationBuilder,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(authenticationBuilder);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = authenticationBuilder.Services.AddOptions<IdentityEventsAuthenticationOptions>()
			.Configure(options => options.AccessToken = configuration.GetRequiredString(
				IdentityEventsAuthenticationOptions.AccessTokenConfigurationKey));

		return authenticationBuilder.AddScheme<AuthenticationSchemeOptions, IdentityEventsAuthenticationHandler>(
			IdentityEventsAuthenticationDefaults.SchemeName,
			_ => { });
	}
}
