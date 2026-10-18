using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.SaveAppearance;

/// <summary>Виконує сценарій appearance для власного персонажа користувача.</summary>
public sealed class CharacterAppearanceSaveUseCase(ICharacterRepository characterRepository, IUnitOfWork unitOfWork, TimeProvider timeProvider)
{
	public Task<Character> ExecuteAsync(User user, Guid characterId, CharacterGender gender, CharacterAppearances appearances,
		CancellationToken cancellationToken = default)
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

			character.ChangeAppearances(appearances, timeProvider.GetUtcNow());
			await characterRepository.SaveAsync(character, token);
			return character;
		}, cancellationToken);
	}
}
