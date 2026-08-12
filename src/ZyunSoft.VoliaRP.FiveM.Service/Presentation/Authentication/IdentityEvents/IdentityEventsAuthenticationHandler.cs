using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using System.Text.Encodings.Web;

using Microsoft.AspNetCore.Authentication;
using Microsoft.Extensions.Options;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.IdentityEvents;

/// <summary>
/// Автентифікує callback-и Identity секретним токеном у route.
/// </summary>
internal sealed class IdentityEventsAuthenticationHandler(
	IOptionsMonitor<AuthenticationSchemeOptions> schemeOptions,
	ILoggerFactory loggerFactory,
	UrlEncoder encoder,
	IOptions<IdentityEventsAuthenticationOptions> authenticationOptions)
	: AuthenticationHandler<AuthenticationSchemeOptions>(schemeOptions, loggerFactory, encoder)
{
	protected override Task<AuthenticateResult> HandleAuthenticateAsync()
	{
		if (!Request.RouteValues.TryGetValue(
			IdentityEventsAuthenticationDefaults.RouteTokenName,
			out var routeTokenValue))
		{
			return Task.FromResult(AuthenticateResult.NoResult());
		}

		var routeToken = routeTokenValue?.ToString();
		var expectedToken = authenticationOptions.Value.AccessToken;

		if (string.IsNullOrWhiteSpace(routeToken) || string.IsNullOrWhiteSpace(expectedToken))
		{
			return Task.FromResult(AuthenticateResult.Fail("Токен callback-а Identity не налаштований."));
		}

		var valid = CryptographicOperations.FixedTimeEquals(
			Encoding.UTF8.GetBytes(routeToken),
			Encoding.UTF8.GetBytes(expectedToken));

		if (!valid)
		{
			return Task.FromResult(AuthenticateResult.Fail("Некоректний токен callback-а Identity."));
		}

		ClaimsIdentity identity = new(
			[
				new Claim(ClaimTypes.NameIdentifier, "zyunsoft-identity"),
				new Claim(ClaimTypes.Name, "ZyunSoft Identity")
			],
			IdentityEventsAuthenticationDefaults.SchemeName);

		return Task.FromResult(AuthenticateResult.Success(
			new AuthenticationTicket(
				new ClaimsPrincipal(identity),
				IdentityEventsAuthenticationDefaults.SchemeName)));
	}
}
