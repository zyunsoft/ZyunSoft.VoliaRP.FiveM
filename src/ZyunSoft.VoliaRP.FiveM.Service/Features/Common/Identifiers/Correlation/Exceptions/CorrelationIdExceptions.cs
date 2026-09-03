using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.Correlation.Exceptions;

/// <summary>
/// Базовий виняток ідентифікатора кореляції.
/// </summary>
public abstract class CorrelationIdException : DomainException
{
	protected CorrelationIdException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(CorrelationIdException))
	{
	}
}

/// <summary>
/// Виникає, коли ідентифікатор кореляції не має значення.
/// </summary>
public sealed class CorrelationIdRequiredException : CorrelationIdException
{
	public CorrelationIdRequiredException()
		: base(
			"correlation_id_required",
			"CorrelationIdRequired",
			"Необхідний ідентифікатор кореляції.")
	{
	}
}
