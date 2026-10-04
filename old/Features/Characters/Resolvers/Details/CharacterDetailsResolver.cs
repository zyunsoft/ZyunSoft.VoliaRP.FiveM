using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Inventories.Modules.Primary;

using CharacterAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Character;
using CharacterDetailsAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.CharacterDetails;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Details;

/// <summary>
/// Розв'язує персонажа разом із його appearance-налаштуваннями та предметами.
/// </summary>
public sealed class CharacterDetailsResolver(
	CharacterAppearanceItemsResolver appearanceItemsResolver,
	InventoryItemRepository inventoryItemRepository,
	CharacterRepository characterRepository)
{
	/// <summary>
	/// Розв'язує персонажа разом із деталями його зовнішності.
	/// </summary>
	public async Task<CharacterDetailsAggregate> ResolveAsync(
		CharacterAggregate character,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);

		CharacterAppearanceItems appearanceItems = await appearanceItemsResolver.ResolveAsync(
			character.ItemInstanceId,
			cancellationToken);

		return new CharacterDetailsAggregate(character, appearanceItems);
	}

	/// <summary>
	/// Розв'язує список активних персонажів користувача разом із деталями їхньої зовнішності.
	/// </summary>
	public async Task<IReadOnlyList<CharacterDetailsAggregate>> ResolveAsync(
		UserId userId,
		CancellationToken cancellationToken = default)
	{
		InventoryId inventoryId = UserPrimaryInventory.IdFor(userId);
		IReadOnlyList<InventoryItem> characterItems = await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			CharacterAggregate.ItemType,
			includeRemoved: false,
			cancellationToken);

		List<CharacterDetailsAggregate> characters = new(characterItems.Count);
		foreach (InventoryItem characterItem in characterItems)
		{
			CharacterAggregate character = await characterRepository.GetAsync(
				characterItem.Id,
				cancellationToken);
			characters.Add(await ResolveAsync(character, cancellationToken));
		}

		return characters;
	}
}
