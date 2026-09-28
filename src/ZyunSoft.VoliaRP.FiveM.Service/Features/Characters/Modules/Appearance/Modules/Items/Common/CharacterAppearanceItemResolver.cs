using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;

/// <summary>
/// Завантажує або створює один типізований предмет зовнішності.
/// </summary>
public abstract class CharacterAppearanceItemResolver<TItem>(
	InventoryItemType itemType,
	InventoryItemRepository inventoryItemRepository,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	InventoryItemCreateOperation inventoryItemCreateOperation,
	CharacterAppearanceItemHistoryRepository historyRepository,
	Func<ItemInstanceId, CancellationToken, Task<TItem>> getTypedItemAsync,
	Func<TItem, CancellationToken, Task<TItem>> saveTypedItemAsync)
	where TItem : CharacterAppearanceItem, ICharacterAppearanceItem<TItem>
{
	/// <summary>
	/// Завантажує або створює предмет цього типу в зазначеному інвентарі.
	/// </summary>
	public async Task<TItem> ResolveAsync(
		InventoryId inventoryId,
		CancellationToken cancellationToken = default)
	{
		InventoryItem? item = (await inventoryItemRepository.FindByTypeAsync(
			inventoryId,
			itemType,
			includeRemoved: false,
			cancellationToken: cancellationToken))
			.SingleOrDefault();

		if (item is null)
		{
			InventoryItemDefinition itemDefinition = await itemDefinitionRepository.GetUniqueByTypeAsync(
				itemType,
				cancellationToken);
			item = (await inventoryItemCreateOperation.ExecuteAsync(
				new InventoryItemCreateParameters(
					inventoryId,
					itemDefinition.Id,
					1,
					new InventoryOperationContext(
						new(InventoryCodeValues.Operation.Sources.ItemCreation),
						inventoryId.OwnerId,
						new(InventoryCodeValues.Operation.Actors.Character),
						inventoryId.OwnerId)),
				cancellationToken)).Value;
		}

		try
		{
			return await getTypedItemAsync(item.Id, cancellationToken);
		}
		catch (CharacterAppearanceItemRequiredException)
		{
			TItem defaultItem = TItem.CreateDefault(item);
			TItem savedItem = await saveTypedItemAsync(
				defaultItem,
				cancellationToken);
			await historyRepository.AppendAsync(
				item.Data.CreatedByOperationId,
				null,
				savedItem,
				cancellationToken);
			return savedItem;
		}
	}
}
