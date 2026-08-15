using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

public sealed class GetCharacterSelectionWorkflow(
	ICharacterRepository characterRepository,
	ICharacterDraftRepository draftRepository)
{
	public async Task<CharacterSelectionResult> ExecuteAsync(
		UserId ownerId,
		CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterOwnerIdRequiredException();
		}

		Character? character = (await characterRepository.FindByOwnerIdAsync(ownerId, cancellationToken)).FirstOrDefault();
		CharacterDraft? draft = await draftRepository.FindActiveAsync(ownerId, character?.Id, cancellationToken);
		CharacterSelectionStatus status = draft is not null
			? CharacterSelectionStatus.Draft
			: character is not null
				? CharacterSelectionStatus.Ready
				: CharacterSelectionStatus.Empty;

		return new CharacterSelectionResult(status, character, draft);
	}
}
