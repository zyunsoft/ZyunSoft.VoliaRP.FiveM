using System.Net;

using Microsoft.Extensions.Localization;

using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryAccess.Presentation.Middleware;

/// <summary>
/// Обмежує вебдоступ для заблокованих країн.
/// </summary>
internal sealed class CountryAccessMiddleware(
	RequestDelegate next,
	ILogger<CountryAccessMiddleware> logger,
	IStringLocalizer<CountryAccessException> localizer)
{
	private static readonly Action<ILogger, string, Exception?> WebAccessRejected = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(1, nameof(WebAccessRejected)),
		"Вебдоступ відхилено для країни {CountryCode}");

	public async Task InvokeAsync(
		HttpContext context,
		CountryAccessWorkflow countryAccess)
	{
		if (IsExcluded(context))
		{
			await next(context);
			return;
		}

		try
		{
			IPAddress ipAddress = context.Connection.RemoteIpAddress
				?? throw new CountryAccessIpRequiredException();

			await countryAccess.ExecuteAsync(
				ipAddress,
				context.RequestAborted);
		}
		catch (BlockedCountryException exception)
		{
			WebAccessRejected(logger, exception.CountryCode ?? string.Empty, exception);

			context.Response.StatusCode = StatusCodes.Status403Forbidden;
			context.Response.ContentType = "text/plain; charset=utf-8";
			await context.Response.WriteAsync(
				localizer["CountryBlocked"].Value,
				context.RequestAborted);
			return;
		}

		await next(context);
	}

	private static bool IsExcluded(HttpContext context)
	{
		return context.Request.Path.StartsWithSegments("/api/fivem")
			|| context.Request.Path.StartsWithSegments("/health");
	}
}
