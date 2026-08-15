using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;

public interface ICharacterDraftRepository
{
	Task<CharacterDraft?> FindByIdAsync(CharacterDraftId id, CancellationToken cancellationToken = default);

	Task<CharacterDraft?> FindActiveAsync(UserId ownerId, CharacterId? characterId, CancellationToken cancellationToken = default);

	Task<CharacterDraft> SaveAsync(CharacterDraft draft, CancellationToken cancellationToken = default);

	/// <summary>Видаляє драфт лише якщо він має очікувану версію.</summary>
	Task<bool> RemoveAsync(CharacterDraftId id, int expectedVersion, CancellationToken cancellationToken = default);
}
