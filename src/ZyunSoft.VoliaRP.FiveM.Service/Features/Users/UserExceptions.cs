using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

/// <summary>
/// Базовий виняток фічі Users.
/// </summary>
public abstract class UserException : DomainException;

public sealed class UserDataRequiredException : UserException;

public sealed class UserRequiredException : UserException;

public sealed class UserIdentityUserIdRequiredException : UserException;

public sealed class UserIdRequiredException : UserException;

public sealed class UserIdMustBeNonNegativeException : UserException;

public sealed class UserSocialClubIdRequiredException : UserException;

public sealed class UserSocialClubIdAlreadyAssignedException : UserException;

public sealed class UserDiscordIdRequiredException : UserException;

public sealed class UserDiscordIdAlreadyAssignedException : UserException;

public sealed class UserDataMismatchException : UserException;

public sealed class UserForSaveNotFoundException : UserException;
