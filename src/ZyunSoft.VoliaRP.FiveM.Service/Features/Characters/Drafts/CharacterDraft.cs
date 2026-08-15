using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;

/// <summary>
/// Незавершений стан створення або редагування персонажа.
/// Не змінює <see cref="Character"/> до явного підтвердження.
/// </summary>
public sealed class CharacterDraft
{
	private CharacterDraft(
		CharacterDraftId id,
		UserId ownerId,
		CharacterId? characterId,
		CharacterData data,
		int version,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		DateTimeOffset expiresAt)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		if (id.Value < 0)
		{
			throw new CharacterDraftIdMustBeNonNegativeException();
		}

		if (characterId is { Value: <= 0 })
		{
			throw new CharacterDraftCharacterIdInvalidException();
		}

		if (data is null)
		{
			throw new CharacterDataRequiredException();
		}

		if (data.OwnerId != ownerId)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		if (version <= 0)
		{
			throw new CharacterDraftVersionInvalidException();
		}

		Id = id;
		OwnerId = ownerId;
		CharacterId = characterId;
		Data = data;
		Version = version;
		CreatedAt = createdAt;
		UpdatedAt = updatedAt;
		ExpiresAt = expiresAt;
	}

	public CharacterDraftId Id { get; }
	public UserId OwnerId { get; }
	public CharacterId? CharacterId { get; }
	public CharacterData Data { get; }
	public int Version { get; }
	public DateTimeOffset CreatedAt { get; }
	public DateTimeOffset UpdatedAt { get; }
	public DateTimeOffset ExpiresAt { get; }

	public CharacterDraft Update(CharacterData data, DateTimeOffset? now = null)
	{
		DateTimeOffset updatedAt = now ?? DateTimeOffset.UtcNow;
		return new CharacterDraft(Id, OwnerId, CharacterId, data, Version, CreatedAt, updatedAt, ExpiresAt);
	}

	public static CharacterDraft Create(
		UserId ownerId,
		CharacterId? characterId,
		CharacterData data,
		DateTimeOffset? now = null,
		TimeSpan? lifetime = null)
	{
		DateTimeOffset createdAt = now ?? DateTimeOffset.UtcNow;
		return new(
			new CharacterDraftId(0),
			ownerId,
			characterId,
			data,
			1,
			createdAt,
			createdAt,
			createdAt.Add(lifetime ?? TimeSpan.FromDays(7)));
	}

	internal static CharacterDraft Restore(
		CharacterDraftId id,
		UserId ownerId,
		CharacterId? characterId,
		CharacterData data,
		int version,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		DateTimeOffset expiresAt)
	{
		return new(id, ownerId, characterId, data, version, createdAt, updatedAt, expiresAt);
	}
}
