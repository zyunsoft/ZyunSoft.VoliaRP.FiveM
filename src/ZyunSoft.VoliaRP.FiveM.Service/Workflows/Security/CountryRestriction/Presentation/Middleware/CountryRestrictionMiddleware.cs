using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Middleware;

/// <summary>
/// Обмежує вебдоступ для заблокованих країн.
/// </summary>
internal sealed class CountryRestrictionMiddleware(
	RequestDelegate next)
{
	private const string CloudflareClientIpHeader = "CF-Connecting-IP";

	public async Task InvokeAsync(
		HttpContext context,
		CountryRestrictionWorkflow countryRestriction)
	{
		if (context.GetEndpoint()?.Metadata.GetMetadata<RequireCountryRestrictionMetadata>() is null)
		{
			await next(context);
			return;
		}

		IPAddress ipAddress = GetCloudflareClientIp(context);

		await countryRestriction.ExecuteAsync(
			ipAddress,
			context.RequestAborted);

		await next(context);
	}

	private static IPAddress GetCloudflareClientIp(HttpContext context)
	{
		var headerValue = context.Request.Headers[CloudflareClientIpHeader].ToString();
		return IPAddress.TryParse(headerValue, out IPAddress? ipAddress)
			? ipAddress
			: throw new CountryRestrictionIpRequiredException();
	}
}
