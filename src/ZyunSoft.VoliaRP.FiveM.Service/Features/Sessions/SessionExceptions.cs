using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

/// <summary>
/// Базовий виняток фічі Sessions.
/// </summary>
public abstract class SessionException : DomainException;

public sealed class SessionTargetInvalidException : SessionException;

public sealed class SessionExternalUserIdRequiredException : SessionException;

public sealed class SessionUserIdRequiredException : SessionException;

public sealed class SessionIdentityCredentialsRequiredException : SessionException;

public sealed class SessionIdRequiredException : SessionException;

public sealed class SessionSecretRequiredException : SessionException;
