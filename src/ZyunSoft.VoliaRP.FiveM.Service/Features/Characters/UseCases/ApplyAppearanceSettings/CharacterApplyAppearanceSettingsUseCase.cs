
using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.ApplyAppearanceSettings;
/// <summary>
/// Застосовує повний набір налаштувань зовнішності персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceSettingsUseCase(
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public Task<Character> ExecuteAsync(
		CharacterApplyAppearanceSettingsParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = await characterRepository.GetForUpdateAsync(
				parameters.CharacterId,
				transactionCancellationToken);
			character.ApplyAppearanceSettings(parameters.AppearanceSettings);
			return await characterRepository.SaveAsync(character, transactionCancellationToken);
		}, cancellationToken);
	}
}
