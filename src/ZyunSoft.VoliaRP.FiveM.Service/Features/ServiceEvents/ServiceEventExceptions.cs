using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents;

/// <summary>
/// Базовий виняток фічі service events.
/// </summary>
public abstract class ServiceEventException : DomainException;

public sealed class ServiceEventTypeRequiredException : ServiceEventException;

public sealed class ServiceEventTypeTooLongException : ServiceEventException;

public sealed class ServiceEventPayloadRequiredException : ServiceEventException;

public sealed class ServiceEventPayloadTypeMismatchException : ServiceEventException;

public sealed class ServiceEventSequenceMustBeNonNegativeException : ServiceEventException;

public sealed class ServiceEventAttemptCountMustBeNonNegativeException : ServiceEventException;

public sealed class ServiceEventSequenceMustBeGreaterThanZeroException : ServiceEventException;

public sealed class ServiceEventSequenceAlreadyAssignedException : ServiceEventException;

public sealed class ServiceEventPollTakeMustBeGreaterThanZeroException : ServiceEventException;

public sealed class ServiceEventLeaseDurationMustBeGreaterThanZeroException : ServiceEventException;

public sealed class ServiceEventAlreadyAcknowledgedException : ServiceEventException;

public sealed class ServiceEventAlreadyLeasedException : ServiceEventException;

public sealed class ServiceEventPayloadTypeNotRegisteredException : ServiceEventException;

public sealed class ServiceEventPayloadTypeInvalidException : ServiceEventException;

public sealed class ServiceEventPayloadDeserializationFailedException : ServiceEventException;

public sealed class ServiceEventPayloadSerializationFailedException : ServiceEventException;

public sealed class ServiceEventContextSerializationFailedException : ServiceEventException;
