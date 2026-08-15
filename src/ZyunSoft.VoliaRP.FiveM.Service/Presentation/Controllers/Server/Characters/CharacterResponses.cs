using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Controllers.Server.Characters;

public sealed class CharacterResponse
{
	public required long Id { get; init; }
	public required CharacterData Data { get; init; }

	public static CharacterResponse FromDomain(Character character)
	{
		ArgumentNullException.ThrowIfNull(character);
		return new CharacterResponse { Id = character.Id.Value, Data = character.Data };
	}
}

public sealed class CharacterDraftResponse
{
	public required long Id { get; init; }
	public long? CharacterId { get; init; }
	public required CharacterData Data { get; init; }
	public required int Version { get; init; }
	public required DateTimeOffset CreatedAt { get; init; }
	public required DateTimeOffset UpdatedAt { get; init; }
	public required DateTimeOffset ExpiresAt { get; init; }

	public static CharacterDraftResponse FromDomain(CharacterDraft draft)
	{
		ArgumentNullException.ThrowIfNull(draft);
		return new CharacterDraftResponse
		{
			Id = draft.Id.Value,
			CharacterId = draft.CharacterId?.Value,
			Data = draft.Data,
			Version = draft.Version,
			CreatedAt = draft.CreatedAt,
			UpdatedAt = draft.UpdatedAt,
			ExpiresAt = draft.ExpiresAt
		};
	}
}

public sealed class CharacterSelectionResponse
{
	public required string Status { get; init; }
	public CharacterResponse? Character { get; init; }
	public CharacterDraftResponse? Draft { get; init; }

	public static CharacterSelectionResponse FromResult(CharacterSelectionResult result)
	{
		ArgumentNullException.ThrowIfNull(result);
		return new CharacterSelectionResponse
		{
			Status = result.Status.ToString().ToLowerInvariant(),
			Character = result.Character is null ? null : CharacterResponse.FromDomain(result.Character),
			Draft = result.Draft is null ? null : CharacterDraftResponse.FromDomain(result.Draft)
		};
	}
}
