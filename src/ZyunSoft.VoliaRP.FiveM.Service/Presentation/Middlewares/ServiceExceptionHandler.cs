using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Middlewares;

/// <summary>Єдина безпечна HTTP-відповідь для необроблених винятків presentation pipeline.</summary>
internal sealed class ServiceExceptionHandler(ILogger<ServiceExceptionHandler> logger) : IExceptionHandler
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

		var domainError = exception is DomainException;
		var statusCode = domainError
			? StatusCodes.Status400BadRequest
			: StatusCodes.Status500InternalServerError;
		if (domainError)
		{
			logger.LogWarning(exception, "Відхилено некоректну доменну операцію {Path}.", httpContext.Request.Path);
		}
		else
		{
			logger.LogError(exception, "Необроблена помилка запиту {Path}.", httpContext.Request.Path);
		}

		httpContext.Response.StatusCode = statusCode;
		await httpContext.Response.WriteAsJsonAsync(
			new ProblemDetails
			{
				Status = statusCode,
				Title = domainError ? "Некоректні дані або стан операції." : "Внутрішня помилка Service."
			},
			cancellationToken);
		return true;
	}
}
