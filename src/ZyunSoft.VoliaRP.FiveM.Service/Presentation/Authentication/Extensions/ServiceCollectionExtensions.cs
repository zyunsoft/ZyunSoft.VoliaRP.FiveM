using Microsoft.AspNetCore.Authentication;

using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.IdentityEvents.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.Extensions;

/// <summary>
/// Компонує authentication-схеми presentation-рівня.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAuthenticationDependencies(
		this IServiceCollection services,
		IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		AuthenticationBuilder authenticationBuilder = services.AddAuthentication();

		_ = authenticationBuilder
			.AddServiceApiAuthentication(configuration)
			.AddIdentityEventsAuthentication(configuration);

		_ = services.AddAuthorizationBuilder();

		return services;
	}
}
