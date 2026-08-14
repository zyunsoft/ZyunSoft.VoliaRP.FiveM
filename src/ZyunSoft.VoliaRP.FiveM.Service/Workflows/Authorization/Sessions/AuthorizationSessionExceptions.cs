using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization.Sessions;

public abstract class AuthorizationSessionException : DomainException;

public sealed class AuthorizationSessionCredentialsRequiredException : AuthorizationSessionException;

public sealed class AuthorizationSessionCredentialsInvalidException : AuthorizationSessionException;

public sealed class AuthorizationSessionUserNotFoundException : AuthorizationSessionException;

public sealed class AuthorizationSessionIdentifierMismatchException : AuthorizationSessionException;
