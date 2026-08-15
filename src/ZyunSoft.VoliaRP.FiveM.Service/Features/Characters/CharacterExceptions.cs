using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>Базовий виняток фічі Characters.</summary>
public abstract class CharacterException : DomainException;

public sealed class CharacterIdMustBeNonNegativeException : CharacterException;

public sealed class CharacterIdMustBePositiveException : CharacterException;

public sealed class CharacterRequiredException : CharacterException;

public sealed class CharacterForSaveNotFoundException : CharacterException;
