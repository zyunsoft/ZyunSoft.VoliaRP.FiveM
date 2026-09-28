using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo;

/// <summary>
/// Завантажує список татуювань з інвентаря зовнішності.
/// </summary>
public sealed class CharacterAppearanceItemTattooListResolver(
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceItemTattooRepository tattooRepository)
{
	/// <summary>
	/// Повертає всі активні татуювання зазначеного інвентаря.
	/// </summary>
	public async Task<IReadOnlyList<CharacterAppearanceItemTattoo>> ResolveAsync(
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		IReadOnlyList<InventoryItem> tattooItems = await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			CharacterAppearanceItemTattoo.ItemType,
			includeRemoved: false,
			cancellationToken: cancellationToken);
		List<CharacterAppearanceItemTattoo> tattoos = new(tattooItems.Count);
		foreach (InventoryItem tattooItem in tattooItems)
		{
			tattoos.Add(await tattooRepository.GetAsync(
				tattooItem.Id,
				cancellationToken));
		}

		return tattoos;
	}
}
