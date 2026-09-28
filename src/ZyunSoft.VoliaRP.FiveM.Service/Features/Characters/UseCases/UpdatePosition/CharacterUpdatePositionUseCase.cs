
using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdatePosition;
/// <summary>
/// Оновлює поточну позицію персонажа.
/// </summary>
public sealed class CharacterUpdatePositionUseCase(
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public Task<Character> ExecuteAsync(
		CharacterUpdatePositionParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = await characterRepository.GetForUpdateAsync(
				parameters.CharacterId,
				transactionCancellationToken);
			character.UpdatePosition(parameters.Position);
			return await characterRepository.SaveAsync(character, transactionCancellationToken);
		}, cancellationToken);
	}
}
