using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Authorization;

public abstract class AuthorizationException : DomainException;

public sealed class AuthorizationCommandRequiredException : AuthorizationException;

public sealed class AuthorizationTargetInvalidException : AuthorizationException;

public sealed class AuthorizationSocialClubIdRequiredException : AuthorizationException;

public sealed class AuthorizationNicknameRequiredException : AuthorizationException;

public sealed class AuthorizationClientIpAddressInvalidException : AuthorizationException;

public sealed class AuthorizationUserNotFoundException : AuthorizationException;

public sealed class AuthorizationIdentifiersNotLinkedException : AuthorizationException;

public sealed class AuthorizationUrlRequiredException : AuthorizationException;

public sealed class AuthorizationStateRequiredException : AuthorizationException;
