using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.List;

/// <summary>
/// Отримує всіх активних персонажів користувача разом із їхніми предметами зовнішності.
/// </summary>
public sealed class CharacterGetListService(
	InventoryItemRepository inventoryItemRepository,
	CharacterGetService characterGetService)
{
	public async Task<IReadOnlyList<CharacterWithAppearanceItems>> ExecuteAsync(
		CharacterGetListParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		InventoryId inventoryId = new(
			InventoryOwnerType.User,
			parameters.UserId.Value,
			InventoryType.Primary);
		IReadOnlyList<InventoryItem> characterItems = await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			InventoryItemType.Character,
			includeRemoved: false,
			definitionCodes: [InventoryItemCode.Character],
			cancellationToken);

		List<CharacterWithAppearanceItems> characters = new(characterItems.Count);
		foreach (InventoryItem characterItem in characterItems)
		{
			characters.Add(await characterGetService.ExecuteAsync(
				new CharacterGetParameters(characterItem.Id),
				cancellationToken));
		}

		return characters;
	}
}
