using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation;

/// <summary>Виконує сценарій complete для власного персонажа користувача.</summary>
public sealed class CharacterCreationCompleteUseCase(ICharacterRepository characterRepository, IUnitOfWork unitOfWork, TimeProvider timeProvider, StarterOutfitGrantOperation starterOutfitGrant)
{
	public Task<Character> ExecuteAsync(User user, Guid characterId, Guid operationId, CharacterGender gender, CharacterAppearances appearances, CharacterName name,
		DateOnly dateOfBirth, string? starterOutfitCode = null, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		if (operationId == Guid.Empty)
		{
			throw new CharacterCreationCommandInvalidException();
		}

		var fingerprint = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(JsonSerializer.Serialize(
			new { gender, appearances, name.FirstName, name.LastName, dateOfBirth, starterOutfitCode }))));
		return unitOfWork.ExecuteAsync(async token =>
		{
			if (!user.GetCharacters().Any(item => item.Id == characterId))
			{
				throw new UserAccessDeniedException();
			}
			// A request may have waited behind a previous commit or a lost HTTP response.
			// Never mutate the stale inventory loaded during controller authorization.
			Character character = await characterRepository.FindByIdForUpdateAsync(characterId, token)
				?? throw new UserAccessDeniedException();
			var applied = await characterRepository.FindCreationCommandAsync(characterId, operationId, token);
			if (applied is not null)
			{
				if (applied != fingerprint)
				{
					throw new CharacterCreationCommandInvalidException();
				}

				return character;
			}
			if (character.Gender != gender)
			{
				throw new CharacterGenderInvalidException();
			}

			DateTimeOffset now = timeProvider.GetUtcNow();
			if (character.Status == CharacterStatus.Creating && !character.HasClothing)
			{
				await starterOutfitGrant.ExecuteAsync(character, user.Id, starterOutfitCode, token);
			}

			character.ChangeAppearances(appearances, now);
			character.Rename(name, now);
			character.ChangeDateOfBirth(new CharacterDateOfBirth(dateOfBirth, DateOnly.FromDateTime(now.UtcDateTime)), now);
			character.CompleteCreation(now);
			await characterRepository.SaveAsync(character, token);
			await characterRepository.RecordCreationCommandAsync(characterId, operationId, fingerprint, token);
			return character;
		}, cancellationToken);
	}
}
