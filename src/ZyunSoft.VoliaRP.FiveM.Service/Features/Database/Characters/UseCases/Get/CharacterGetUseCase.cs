using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.ResolveAppearanceItems;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get;

/// <summary>
/// Отримує персонажа разом із його appearance-налаштуваннями та предметами.
/// </summary>
public sealed class CharacterGetUseCase(
	CharacterRepository characterRepository,
	CharacterAppearanceItemsResolveUseCase appearanceItemsResolveUseCase)
{
	public async Task<CharacterWithAppearanceItems> ExecuteAsync(
		CharacterGetParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		Character character = await characterRepository.GetAsync(
			parameters.CharacterId,
			cancellationToken);
		CharacterAppearanceItems appearanceItems = await appearanceItemsResolveUseCase.ExecuteAsync(
			new CharacterAppearanceItemsResolveParameters(
				character.ItemInstanceId),
			cancellationToken);

		return new CharacterWithAppearanceItems(character, appearanceItems);
	}
}
