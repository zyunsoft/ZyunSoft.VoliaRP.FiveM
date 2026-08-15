using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

public sealed class UpdateCharacterDraftWorkflow(ICharacterDraftRepository draftRepository)
{
	public async Task<CharacterDraft> ExecuteAsync(
		UserId ownerId,
		CharacterDraftId draftId,
		int expectedVersion,
		CharacterData data,
		CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		if (expectedVersion <= 0)
		{
			throw new CharacterDraftVersionInvalidException();
		}

		CharacterDraft draft = await draftRepository.FindByIdAsync(draftId, cancellationToken)
			?? throw new CharacterDraftNotFoundException();
		if (draft.OwnerId != ownerId)
		{
			throw new CharacterDraftOwnerMismatchException();
		}

		if (draft.Version != expectedVersion)
		{
			throw new CharacterDraftConcurrencyException();
		}

		if (draft.ExpiresAt <= DateTimeOffset.UtcNow)
		{
			throw new CharacterDraftNotFoundException();
		}
		if (data.OwnerId != draft.OwnerId
			|| data.Status != draft.Data.Status
			|| data.Model != draft.Data.Model)
		{
			throw new CharacterDraftProtectedDataChangedException();
		}

		if (draft.CharacterId is null)
		{
			CharacterCreationPolicy.Validate(data);
		}

		return await draftRepository.SaveAsync(draft.Update(data), cancellationToken);
	}
}
