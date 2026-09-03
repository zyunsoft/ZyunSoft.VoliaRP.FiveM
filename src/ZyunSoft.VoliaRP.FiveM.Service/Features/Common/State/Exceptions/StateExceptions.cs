using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Exceptions;

/// <summary>
/// Базовий виняток некоректного стану.
/// </summary>
public abstract class StateException : DomainException
{
	protected StateException(
		string code,
		string messageKey,
		string defaultMessage,
		int statusCode = 400)
		: base(code, messageKey, defaultMessage, statusCode, typeof(StateException))
	{
	}
}

/// <summary>
/// Виникає, коли стан не є JSON-об'єктом.
/// </summary>
public sealed class StateValueInvalidException : StateException
{
	public StateValueInvalidException()
		: base(
			"state_value_invalid",
			"StateValueInvalid",
			"Стан має бути JSON-об'єктом.")
	{
	}
}

/// <summary>
/// Виникає, коли ревізія стану некоректна.
/// </summary>
public sealed class StateRevisionInvalidException : StateException
{
	public StateRevisionInvalidException()
		: base(
			"state_revision_invalid",
			"StateRevisionInvalid",
			"Ревізія стану має бути більшою за нуль.")
	{
	}
}

/// <summary>
/// Виникає, коли JSON-значення стану відсутнє.
/// </summary>
public sealed class StateJsonRequiredException : StateException
{
	public StateJsonRequiredException()
		: base(
			"state_json_required",
			"StateJsonRequired",
			"Необхідно передати стан у форматі JSON.")
	{
	}
}

/// <summary>
/// Виникає, коли стан неможливо розібрати як JSON.
/// </summary>
public sealed class StateJsonInvalidException : StateException
{
	public StateJsonInvalidException()
		: base(
			"state_json_invalid",
			"StateJsonInvalid",
			"Стан має некоректний формат JSON.")
	{
	}
}
