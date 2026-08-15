using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;

public abstract class CharacterDraftException : DomainException;

public sealed class CharacterDraftRequiredException : CharacterDraftException;

public sealed class CharacterDraftOwnerIdRequiredException : CharacterDraftException;

public sealed class CharacterDraftIdMustBeNonNegativeException : CharacterDraftException;

public sealed class CharacterDraftIdMustBePositiveException : CharacterDraftException;

public sealed class CharacterDraftVersionInvalidException : CharacterDraftException;

public sealed class CharacterDraftCharacterIdInvalidException : CharacterDraftException;

public sealed class CharacterDraftConcurrencyException : CharacterDraftException;

public sealed class CharacterDraftNotFoundException : CharacterDraftException;

public sealed class CharacterDraftOwnerMismatchException : CharacterDraftException;

public sealed class CharacterDraftProtectedDataChangedException : CharacterDraftException;
