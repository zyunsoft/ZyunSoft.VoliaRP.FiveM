using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Characters;

public sealed class StartCharacterDraftWorkflow(
	ICharacterRepository characterRepository,
	ICharacterDraftRepository draftRepository)
{
	public async Task<CharacterDraft> ExecuteAsync(
		UserId ownerId,
		CharacterModelGender gender,
		CancellationToken cancellationToken = default)
	{
		if (ownerId.Value <= 0)
		{
			throw new CharacterDraftOwnerIdRequiredException();
		}

		if (!Enum.IsDefined(gender))
		{
			throw new CharacterModelGenderInvalidException();
		}

		Character? character = (await characterRepository.FindByOwnerIdAsync(ownerId, cancellationToken)).FirstOrDefault();
		CharacterId? characterId = character?.Id;
		CharacterDraft? existingDraft = await draftRepository.FindActiveAsync(ownerId, characterId, cancellationToken);
		if (existingDraft is not null)
		{
			// Стать можна змінити лише для нового, ще не підтвердженого
			// персонажа. Для редактора існуючого персонажа модель не підміняємо.
			if (existingDraft.CharacterId is null && existingDraft.Data.Model.Gender != gender)
			{
				return await draftRepository.SaveAsync(
					existingDraft.Update(CharacterDataDefaults.Create(ownerId, gender)),
					cancellationToken);
			}

			return existingDraft;
		}

		CharacterData data = character?.Data ?? CharacterDataDefaults.Create(ownerId, gender);
		return await draftRepository.SaveAsync(
			CharacterDraft.Create(ownerId, characterId, data),
			cancellationToken);
	}
}
