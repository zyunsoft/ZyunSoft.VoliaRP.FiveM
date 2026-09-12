using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Save;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Rename;

/// <summary>
/// Перейменовує персонажа.
/// </summary>
public sealed class CharacterRenameUseCase(CharacterSaveService characterSaveService)
{
	public async Task<Character> ExecuteAsync(
		CharacterRenameParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.Rename(parameters.Name);
		return await characterSaveService.ExecuteAsync(
			new CharacterSaveParameters(parameters.Character),
			cancellationToken);
	}
}
