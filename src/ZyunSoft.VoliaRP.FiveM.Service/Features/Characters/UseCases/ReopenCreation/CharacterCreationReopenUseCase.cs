using System.Security.Cryptography;
using System.Text;

using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ReopenCreation;

/// <summary>Повертає власного персонажа до редактора, зберігаючи одяг, здоров’я та позицію.</summary>
public sealed class CharacterCreationReopenUseCase(ICharacterRepository repository, IUnitOfWork unitOfWork, TimeProvider timeProvider)
{
	private static readonly string Fingerprint = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes("character.creation.reopen")));
	public Task<Character> ExecuteAsync(User user, Guid characterId, Guid operationId, CancellationToken cancellationToken = default)
	{
		if (operationId == Guid.Empty)
		{
			throw new CharacterCreationCommandInvalidException();
		}

		return unitOfWork.ExecuteAsync(async token =>
		{
			if (!user.GetCharacters().Any(item => item.Id == characterId))
			{
				throw new UserAccessDeniedException();
			}

			Character character = await repository.FindByIdForUpdateAsync(characterId, token) ?? throw new UserAccessDeniedException();
			var applied = await repository.FindCreationCommandAsync(characterId, operationId, token);
			if (applied is not null)
			{
				if (applied != Fingerprint)
				{
					throw new CharacterCreationCommandInvalidException();
				}

				return character;
			}
			character.ReopenCreation(timeProvider.GetUtcNow());
			await repository.SaveAsync(character, token);
			await repository.RecordCreationCommandAsync(characterId, operationId, Fingerprint, token);
			return character;
		}, cancellationToken);
	}
}
