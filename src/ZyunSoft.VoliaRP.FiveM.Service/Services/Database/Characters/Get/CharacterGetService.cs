using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Resolve;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get;

/// <summary>
/// Отримує персонажа разом із його appearance-налаштуваннями та предметами.
/// </summary>
public sealed class CharacterGetService(
	CharacterRepository characterRepository,
	CharacterAppearanceItemsResolveWorkflow appearanceItemsResolveWorkflow)
{
	public async Task<CharacterWithAppearanceItems> ExecuteAsync(
		CharacterGetParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		Character character = await characterRepository.GetAsync(
			parameters.CharacterId,
			cancellationToken);
		CharacterAppearanceItems appearanceItems = await appearanceItemsResolveWorkflow.ExecuteAsync(
			new CharacterAppearanceItemsResolveParameters(
				character.ItemInstanceId),
			cancellationToken);

		return new CharacterWithAppearanceItems(character, appearanceItems);
	}
}
