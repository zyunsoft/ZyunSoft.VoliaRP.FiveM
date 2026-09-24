using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Character;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identity;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Resolvers.Characters;

/// <summary>
/// Розв'язує всіх активних персонажів користувача разом із їхніми предметами зовнішності.
/// </summary>
public sealed class CharactersResolver(
	InventoryItemRepository inventoryItemRepository,
	CharacterResolver characterResolver)
{
	public async Task<IReadOnlyList<CharacterDetails>> ResolveAsync(
		UserId userId,
		CancellationToken cancellationToken = default)
	{
		InventoryId inventoryId = new(
			UserInventoryCodes.OwnerType,
			userId.Value,
			UserInventoryCodes.PrimaryInventoryType);
		IReadOnlyList<InventoryItem> characterItems = await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			CharacterInventoryItemTypes.Character,
			includeRemoved: false,
			definitionCodes: [CharacterInventoryItemCodes.Character],
			cancellationToken);

		List<CharacterDetails> characters = new(characterItems.Count);
		foreach (InventoryItem characterItem in characterItems)
		{
			characters.Add(await characterResolver.ResolveAsync(
				characterItem.Id,
				cancellationToken));
		}

		return characters;
	}
}
