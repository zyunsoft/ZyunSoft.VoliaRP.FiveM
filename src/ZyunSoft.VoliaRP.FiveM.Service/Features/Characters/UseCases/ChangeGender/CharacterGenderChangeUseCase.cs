using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender;

/// <summary>Виконує сценарій gender для власного персонажа користувача.</summary>
public sealed class CharacterGenderChangeUseCase(ICharacterRepository characterRepository, IUnitOfWork unitOfWork, TimeProvider timeProvider)
{
	public Task<Character> ExecuteAsync(User user, Guid characterId, CharacterGender gender,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		return unitOfWork.ExecuteAsync(async token =>
		{
			Character character = user.GetCharacters().SingleOrDefault(item => item.Id == characterId)
				?? throw new UserAccessDeniedException();
			character.ChangeGender(gender, timeProvider.GetUtcNow());
			await characterRepository.SaveAsync(character, token);
			return character;
		}, cancellationToken);
	}
}
