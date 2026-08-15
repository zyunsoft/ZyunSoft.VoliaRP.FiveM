using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>Зберігає та читає персонажів користувача.</summary>
public interface ICharacterRepository
{
	Task<Character?> FindByIdAsync(CharacterId id, CancellationToken cancellationToken = default);

	Task<IReadOnlyList<Character>> FindByOwnerIdAsync(UserId ownerId, CancellationToken cancellationToken = default);

	Task<Character> SaveAsync(CharacterData data, CancellationToken cancellationToken = default);

	Task<Character> SaveAsync(CharacterId id, CharacterData data, CancellationToken cancellationToken = default);

	Task<Character> SaveAsync(Character character, CancellationToken cancellationToken = default);
}
