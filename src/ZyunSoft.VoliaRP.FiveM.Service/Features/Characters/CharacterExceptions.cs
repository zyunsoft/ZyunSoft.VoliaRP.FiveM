using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>Базовий виняток фічі Characters.</summary>
public abstract class CharacterException : DomainException;

public sealed class CharacterDataRequiredException : CharacterException;

public sealed class CharacterOwnerIdRequiredException : CharacterException;

public sealed class CharacterIdMustBeNonNegativeException : CharacterException;

public sealed class CharacterIdMustBePositiveException : CharacterException;
