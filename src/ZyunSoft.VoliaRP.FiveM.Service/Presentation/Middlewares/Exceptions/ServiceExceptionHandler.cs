using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Localization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares.Exceptions;

/// <summary>Єдина безпечна HTTP-відповідь для необроблених винятків presentation pipeline.</summary>
internal sealed class ServiceExceptionHandler(
	ILogger<ServiceExceptionHandler> logger,
	IStringLocalizerFactory localizerFactory) : IExceptionHandler
{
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
			: GetLocalizedMessage(typeof(ServiceErrorsResource), "Internal", "Внутрішня помилка Service.");
		if (domainError is not null)
		{
			logger.LogWarning(exception, "Відхилено некоректну доменну операцію {Path}.", httpContext.Request.Path);
		}
		else
		{
			logger.LogError(exception, "Необроблена помилка запиту {Path}.", httpContext.Request.Path);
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
