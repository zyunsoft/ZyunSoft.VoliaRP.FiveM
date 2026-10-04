
using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Rename;
/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameUseCase(
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public Task<Character> ExecuteAsync(
		CharacterRenameParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = await characterRepository.GetForUpdateAsync(
				parameters.CharacterId,
				transactionCancellationToken);
			character.Rename(parameters.Name);
			return await characterRepository.SaveAsync(character, transactionCancellationToken);
		}, cancellationToken);
	}
}
