namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename;

/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameUseCase(CharacterRepository characterRepository)
{
	public async Task<Character> ExecuteAsync(
		CharacterRenameParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.Rename(parameters.Name);
		return await characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
