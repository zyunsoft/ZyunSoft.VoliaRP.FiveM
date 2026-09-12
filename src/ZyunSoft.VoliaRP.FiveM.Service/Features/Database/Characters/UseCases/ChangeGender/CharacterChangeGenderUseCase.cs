namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ChangeGender;

/// <summary>
/// Змінює базовий параметр персонажа — його стать.
/// </summary>
public sealed class CharacterChangeGenderUseCase(CharacterRepository characterRepository)
{
	public async Task<Character> ExecuteAsync(
		CharacterChangeGenderParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.ChangeGender(parameters.Gender);
		return await characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
