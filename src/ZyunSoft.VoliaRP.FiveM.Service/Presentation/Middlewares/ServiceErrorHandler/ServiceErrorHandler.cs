using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.ServiceErrorHandler.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.ServiceErrorHandler;

/// <summary>
/// Формує єдину безпечну HTTP-відповідь для необроблених помилок presentation pipeline.
/// </summary>
internal sealed class ServiceErrorHandler(
	ILogger<ServiceErrorHandler> logger,
	IStringLocalizerFactory localizerFactory) : IExceptionHandler
{
	private static readonly Action<ILogger, string, Exception?> DomainOperationRejected = LoggerMessage.Define<string>(
		LogLevel.Warning,
		new EventId(1, nameof(DomainOperationRejected)),
		"Відхилено некоректну доменну операцію {Path}.");

	private static readonly Action<ILogger, string, Exception?> UnhandledRequestFailed = LoggerMessage.Define<string>(
		LogLevel.Error,
		new EventId(2, nameof(UnhandledRequestFailed)),
		"Необроблена помилка запиту {Path}.");

	public async ValueTask<bool> TryHandleAsync(
		HttpContext httpContext,
		Exception exception,
		CancellationToken cancellationToken)
	{
		if (exception is OperationCanceledException && httpContext.RequestAborted.IsCancellationRequested)
		{
			return true;
		}
		if (httpContext.Response.HasStarted)
		{
			return false;
		}

		DomainException? domainError = exception as DomainException;
		var statusCode = domainError?.StatusCode ?? StatusCodes.Status500InternalServerError;
		var errorCode = domainError?.Code ?? "internal_error";
		var message = domainError is not null
			? GetLocalizedMessage(domainError.ResourceType, domainError.MessageKey, domainError.DefaultMessage)
			: GetLocalizedMessage(typeof(ServiceErrorsException), "Internal", "Внутрішня помилка Service.");
		if (domainError is not null && domainError.StatusCode < StatusCodes.Status500InternalServerError)
		{
			DomainOperationRejected(logger, httpContext.Request.Path.ToString(), exception);
		}
		else
		{
			UnhandledRequestFailed(logger, httpContext.Request.Path.ToString(), exception);
		}

		httpContext.Response.StatusCode = statusCode;
		ProblemDetails problemDetails = new()
		{
			Status = statusCode,
			Title = message
		};
		problemDetails.Extensions["code"] = errorCode;
		problemDetails.Extensions["traceId"] = httpContext.TraceIdentifier;

		await httpContext.Response.WriteAsJsonAsync(
			problemDetails,
			cancellationToken);
		return true;
	}

	private string GetLocalizedMessage(Type resourceType, string key, string fallback)
	{
		IStringLocalizer localizer = localizerFactory.Create(resourceType);
		LocalizedString localizedMessage = localizer[key];
		return localizedMessage.ResourceNotFound ? fallback : localizedMessage.Value;
	}
}
