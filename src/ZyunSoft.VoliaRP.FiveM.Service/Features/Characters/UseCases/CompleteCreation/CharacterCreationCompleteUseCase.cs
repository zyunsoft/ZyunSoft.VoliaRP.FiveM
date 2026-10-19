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
	public Task<Character> ExecuteAsync(User user, Guid characterId, CharacterGender gender, CharacterAppearances appearances, CharacterName name,
		DateOnly dateOfBirth, string? starterOutfitCode = null, CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		return unitOfWork.ExecuteAsync(async token =>
		{
			Character character = user.GetCharacters().SingleOrDefault(item => item.Id == characterId)
				?? throw new UserAccessDeniedException();
			if (character.Gender != gender)
			{
				throw new CharacterGenderInvalidException();
			}

			DateTimeOffset now = timeProvider.GetUtcNow();
			if (character.Status == CharacterStatus.Creating)
			{
				await starterOutfitGrant.ExecuteAsync(character, user.Id, starterOutfitCode, token);
			}

			character.ChangeAppearances(appearances, now);
			character.Rename(name, now);
			character.ChangeDateOfBirth(new CharacterDateOfBirth(dateOfBirth, DateOnly.FromDateTime(now.UtcDateTime)), now);
			character.CompleteCreation(now);
			await characterRepository.SaveAsync(character, token);
			return character;
		}, cancellationToken);
	}
}
