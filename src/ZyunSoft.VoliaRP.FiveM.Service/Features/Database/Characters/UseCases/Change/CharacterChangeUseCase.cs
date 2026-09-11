namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Change;

/// <summary>
/// Змінює базовий параметр персонажа — його стать.
/// </summary>
public sealed class CharacterChangeUseCase(CharacterRepository characterRepository)
{
	public async Task<Character> ExecuteAsync(
		CharacterChangeParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.ChangeGender(parameters.Gender);
		return await characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
