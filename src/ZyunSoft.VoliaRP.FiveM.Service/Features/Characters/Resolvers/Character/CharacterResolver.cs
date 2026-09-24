using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

using CharacterAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Character;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Character;

/// <summary>
/// Розв'язує персонажа разом із його appearance-налаштуваннями та предметами.
/// </summary>
public sealed class CharacterResolver(
	CharacterRepository characterRepository,
	CharacterAppearanceItemsResolver appearanceItemsResolver)
{
	public async Task<CharacterDetails> ResolveAsync(
		ItemInstanceId characterId,
		CancellationToken cancellationToken = default)
	{
		CharacterAggregate character = await characterRepository.GetAsync(
			characterId,
			cancellationToken);
		CharacterAppearanceItems appearanceItems = await appearanceItemsResolver.ResolveAsync(
			character.ItemInstanceId,
			cancellationToken);

		return new CharacterDetails(character, appearanceItems);
	}
}
