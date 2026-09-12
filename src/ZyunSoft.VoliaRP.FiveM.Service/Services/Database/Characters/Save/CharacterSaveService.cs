using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Save;

/// <summary>
/// Зберігає агрегат персонажа.
/// </summary>
public sealed class CharacterSaveService(CharacterRepository characterRepository)
{
	public Task<Character> ExecuteAsync(
		CharacterSaveParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
