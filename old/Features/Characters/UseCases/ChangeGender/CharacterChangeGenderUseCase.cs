
using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ChangeGender;
/// <summary>
/// Змінює базовий параметр персонажа — його стать.
/// </summary>
public sealed class CharacterChangeGenderUseCase(
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public Task<Character> ExecuteAsync(
		CharacterChangeGenderParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = await characterRepository.GetForUpdateAsync(
				parameters.CharacterId,
				transactionCancellationToken);
			character.ChangeGender(parameters.Gender);
			return await characterRepository.SaveAsync(character, transactionCancellationToken);
		}, cancellationToken);
	}
}
