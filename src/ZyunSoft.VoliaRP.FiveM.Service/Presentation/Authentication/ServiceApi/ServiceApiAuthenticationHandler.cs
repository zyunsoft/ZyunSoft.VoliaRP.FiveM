using System.Net.Http.Headers;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using System.Text.Encodings.Web;

using Microsoft.AspNetCore.Authentication;
using Microsoft.Extensions.Options;
using Microsoft.Extensions.Primitives;
using Microsoft.Net.Http.Headers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Authentication.ServiceApi;

/// <summary>
/// Авторизує запити від FiveM сервера через статичний bearer token.
/// </summary>
internal sealed class ServiceApiAuthenticationHandler(
	IOptionsMonitor<AuthenticationSchemeOptions> schemeOptions,
	ILoggerFactory loggerFactory,
	UrlEncoder encoder,
	IOptions<ServiceApiAuthenticationOptions> serviceApiAuthenticationOptions)
	: AuthenticationHandler<AuthenticationSchemeOptions>(schemeOptions, loggerFactory, encoder)
{
	private const string BearerScheme = "Bearer";

	protected override Task<AuthenticateResult> HandleAuthenticateAsync()
	{
		if (!Request.Headers.TryGetValue(HeaderNames.Authorization, out StringValues authorizationHeaderValues))
		{
			return Task.FromResult(AuthenticateResult.NoResult());
		}

		var authorizationHeader = authorizationHeaderValues.FirstOrDefault();
		if (string.IsNullOrWhiteSpace(authorizationHeader))
		{
			return Task.FromResult(AuthenticateResult.NoResult());
		}

		if (!AuthenticationHeaderValue.TryParse(authorizationHeader, out AuthenticationHeaderValue? parsedHeader))
		{
			return Task.FromResult(AuthenticateResult.Fail("Некоректний заголовок авторизації."));
		}

		if (!string.Equals(parsedHeader.Scheme, BearerScheme, StringComparison.OrdinalIgnoreCase))
		{
			return Task.FromResult(AuthenticateResult.NoResult());
		}

		var expectedAccessToken = serviceApiAuthenticationOptions.Value.AccessToken;
		if (string.IsNullOrWhiteSpace(parsedHeader.Parameter)
			|| !CryptographicOperations.FixedTimeEquals(
				Encoding.UTF8.GetBytes(parsedHeader.Parameter),
				Encoding.UTF8.GetBytes(expectedAccessToken)))
		{
			return Task.FromResult(AuthenticateResult.Fail("Некоректний токен доступу."));
		}

		List<Claim> claims =
		[
			new(ClaimTypes.NameIdentifier, "fivem-server"),
			new(ClaimTypes.Name, "FiveM Server")
		];

		var hasUserId = Request.Headers.TryGetValue(
			ServiceApiAuthenticationDefaults.UserIdHeaderName,
			out StringValues userIdHeaderValues);
		if (hasUserId)
		{
			var userIdHeader = userIdHeaderValues.FirstOrDefault();
			if (!Guid.TryParse(
				userIdHeader,
				out Guid userId)
				|| userId == Guid.Empty)
			{
				return Task.FromResult(AuthenticateResult.Fail(
					"Некоректний ідентифікатор користувача."));
			}

			claims.Add(new(
				ServiceApiAuthenticationDefaults.UserIdClaimType,
				userId.ToString("D")));
		}

		if (Request.Headers.TryGetValue(
			ServiceApiAuthenticationDefaults.CharacterIdHeaderName,
			out StringValues characterIdHeaderValues))
		{
			var characterIdHeader = characterIdHeaderValues.FirstOrDefault();
			if (!hasUserId
				|| !Guid.TryParse(characterIdHeader, out Guid characterId)
				|| characterId == Guid.Empty)
			{
				return Task.FromResult(AuthenticateResult.Fail(
					"Некоректний ідентифікатор персонажа."));
			}

			claims.Add(new(
				ServiceApiAuthenticationDefaults.CharacterIdClaimType,
				characterId.ToString("D")));
		}

		ClaimsIdentity identity = new(claims, ServiceApiAuthenticationDefaults.SchemeName);
		ClaimsPrincipal principal = new(identity);
		AuthenticationTicket ticket = new(principal, ServiceApiAuthenticationDefaults.SchemeName);

		return Task.FromResult(AuthenticateResult.Success(ticket));
	}
}
