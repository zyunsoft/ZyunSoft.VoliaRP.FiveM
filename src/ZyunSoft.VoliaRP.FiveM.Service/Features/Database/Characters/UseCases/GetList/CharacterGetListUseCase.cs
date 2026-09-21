using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.GetList;

/// <summary>
/// Отримує всіх активних персонажів користувача разом із їхніми предметами зовнішності.
/// </summary>
public sealed class CharacterGetListUseCase(
	InventoryItemRepository inventoryItemRepository,
	CharacterGetUseCase characterGetUseCase)
{
	public async Task<IReadOnlyList<CharacterWithAppearanceItems>> ExecuteAsync(
		CharacterGetListParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		InventoryId inventoryId = new(
			UserInventoryCodes.OwnerType,
			parameters.UserId.Value,
			UserInventoryCodes.PrimaryInventoryType);
		IReadOnlyList<InventoryItem> characterItems = await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			CharacterInventoryItemTypes.Character,
			includeRemoved: false,
			definitionCodes: [CharacterInventoryItemCodes.Character],
			cancellationToken);

		List<CharacterWithAppearanceItems> characters = new(characterItems.Count);
		foreach (InventoryItem characterItem in characterItems)
		{
			characters.Add(await characterGetUseCase.ExecuteAsync(
				new CharacterGetParameters(characterItem.Id),
				cancellationToken));
		}

		return characters;
	}
}
