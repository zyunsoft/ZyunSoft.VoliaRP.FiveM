namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ApplyAppearanceSettings;

/// <summary>
/// Застосовує повний набір налаштувань зовнішності персонажа.
/// </summary>
public sealed class CharacterApplyAppearanceSettingsUseCase(CharacterRepository characterRepository)
{
	public async Task<Character> ExecuteAsync(
		CharacterApplyAppearanceSettingsParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.ApplyAppearanceSettings(parameters.AppearanceSettings);
		return await characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
