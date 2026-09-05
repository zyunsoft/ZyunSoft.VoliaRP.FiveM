using Microsoft.Extensions.Localization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess.Presentation.Middleware;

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
		CountryAccessPolicy policy)
	{
		if (IsExcluded(context))
		{
			await next(context);
			return;
		}

		CountryAccessResult access = await policy.CheckAsync(
			context.Connection.RemoteIpAddress?.ToString(),
			context.RequestAborted);

		if (!access.IsBlocked)
		{
			await next(context);
			return;
		}

		WebAccessRejected(logger, access.CountryCode ?? string.Empty, null);

		context.Response.StatusCode = StatusCodes.Status403Forbidden;
		context.Response.ContentType = "text/plain; charset=utf-8";
		await context.Response.WriteAsync(
			localizer["CountryBlocked"].Value,
			context.RequestAborted);
	}

	private static bool IsExcluded(HttpContext context)
	{
		return context.Request.Path.StartsWithSegments("/api/fivem")
			|| context.Request.Path.StartsWithSegments("/health");
	}
}
