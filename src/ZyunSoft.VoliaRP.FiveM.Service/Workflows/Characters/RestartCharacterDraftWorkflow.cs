using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

public sealed class RestartCharacterDraftWorkflow(ICharacterDraftRepository draftRepository)
{
	public async Task ExecuteAsync(UserId ownerId, CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		CharacterDraft? draft = await draftRepository.FindActiveAsync(ownerId, null, cancellationToken);
		if (draft is null)
		{
			return;
		}

		if (draft.CharacterId is not null)
		{
			throw new CharacterDraftRestartNotAllowedException();
		}

		if (!await draftRepository.RemoveAsync(draft.Id, draft.Version, cancellationToken))
		{
			throw new CharacterDraftConcurrencyException();
		}
	}
}
