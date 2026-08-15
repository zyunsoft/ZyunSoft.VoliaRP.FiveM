using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

/// <summary>Атомарно застосовує draft до нового або існуючого персонажа.</summary>
public sealed class FinalizeCharacterDraftWorkflow(
	ICharacterDraftRepository draftRepository,
	ICharacterRepository characterRepository,
	PostgreSqlTransaction transaction)
{
	public async Task<Character> ExecuteAsync(
		UserId ownerId,
		CharacterDraftId draftId,
		CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		CharacterDraft draft = await draftRepository.FindByIdAsync(draftId, cancellationToken)
			?? throw new CharacterDraftNotFoundException();
		if (draft.OwnerId != ownerId)
		{
			throw new CharacterDraftOwnerMismatchException();
		}
		if (draft.CharacterId is null)
		{
			CharacterCreationPolicy.Validate(draft.Data);
		}

		return await transaction.ExecuteAsync(async token =>
		{
			Character character = draft.CharacterId is null
				? await characterRepository.SaveAsync(draft.Data, token)
				: await characterRepository.SaveAsync(draft.CharacterId.Value, draft.Data, token);

			if (!await draftRepository.RemoveAsync(draft.Id, draft.Version, token))
			{
				throw new CharacterDraftNotFoundException();
			}

			return character;
		}, cancellationToken);
	}
}
