namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.UpdatePosition;

/// <summary>
/// Оновлює поточну позицію персонажа.
/// </summary>
public sealed class CharacterUpdatePositionUseCase(CharacterRepository characterRepository)
{
	public async Task<Character> ExecuteAsync(
		CharacterUpdatePositionParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		parameters.Character.UpdatePosition(parameters.Position);
		return await characterRepository.SaveAsync(parameters.Character, cancellationToken);
	}
}
