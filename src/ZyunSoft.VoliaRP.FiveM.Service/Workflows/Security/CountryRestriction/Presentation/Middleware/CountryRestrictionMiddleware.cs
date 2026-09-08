using System.Net;

using Microsoft.Extensions.Localization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.UseCases.EnsureCountryAccess.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation.Middleware;

/// <summary>
/// Обмежує вебдоступ для заблокованих країн.
/// </summary>
internal sealed class CountryRestrictionMiddleware(
	RequestDelegate next,
	ILogger<CountryRestrictionMiddleware> logger,
	IStringLocalizer<CountryAccessException> localizer)
{
	private const string CloudflareClientIpHeader = "CF-Connecting-IP";

	private static readonly Action<ILogger, string, Exception?> WebAccessRejected = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(1, nameof(WebAccessRejected)),
		"Вебдоступ відхилено для країни {CountryCode}");

	public async Task InvokeAsync(
		HttpContext context,
		CountryRestrictionWorkflow countryRestriction)
	{
		if (context.GetEndpoint()?.Metadata.GetMetadata<RequireCountryRestrictionMetadata>() is null)
		{
			await next(context);
			return;
		}

		try
		{
			IPAddress ipAddress = GetCloudflareClientIp(context);

			await countryRestriction.ExecuteAsync(
				ipAddress,
				context.RequestAborted);
		}
		catch (CountryAccessDeniedException exception)
		{
			WebAccessRejected(logger, exception.CountryCode ?? string.Empty, exception);

			context.Response.StatusCode = StatusCodes.Status403Forbidden;
			context.Response.ContentType = "text/plain; charset=utf-8";
			await context.Response.WriteAsync(
				localizer["CountryAccessDenied"].Value,
				context.RequestAborted);
			return;
		}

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
