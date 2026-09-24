using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

using InventoryAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Inventory;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Items;

/// <summary>
/// Завантажує або створює дефолтні typed-предмети зовнішності персонажа одним агрегатом.
/// </summary>
public sealed class CharacterAppearanceItemsResolver(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemRepository inventoryItemRepository,
	CharacterAppearanceItemBeardRepository beardRepository,
	CharacterAppearanceItemBlushRepository blushRepository,
	CharacterAppearanceItemEyebrowRepository eyebrowRepository,
	CharacterAppearanceItemHairRepository hairRepository,
	CharacterAppearanceItemLipstickRepository lipstickRepository,
	CharacterAppearanceItemMakeupRepository makeupRepository,
	CharacterAppearanceItemTattooRepository tattooRepository,
	InventoryItemCreateUseCase inventoryItemCreateUseCase,
	IUnitOfWork unitOfWork)
{
	public Task<CharacterAppearanceItems> ResolveAsync(
		ItemInstanceId characterId,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => GetAsync(
				characterId,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<CharacterAppearanceItems> GetAsync(
		ItemInstanceId characterId,
		CancellationToken cancellationToken)
	{
		InventoryAggregate inventory = await appearanceInventoryResolver.ResolveAsync(
			characterId,
			createIfMissing: true,
			cancellationToken);

		CharacterAppearanceItemBeard beard = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Beard,
			CharacterAppearanceItemCodes.Beard,
			beardRepository.GetAsync,
			beardRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemBlush blush = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Blush,
			CharacterAppearanceItemCodes.Blush,
			blushRepository.GetAsync,
			blushRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemEyebrow eyebrow = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Eyebrow,
			CharacterAppearanceItemCodes.Eyebrow,
			eyebrowRepository.GetAsync,
			eyebrowRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemHair hair = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Hair,
			CharacterAppearanceItemCodes.Hair,
			hairRepository.GetAsync,
			hairRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemLipstick lipstick = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Lipstick,
			CharacterAppearanceItemCodes.Lipstick,
			lipstickRepository.GetAsync,
			lipstickRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemMakeup makeup = await GetSingleAsync(
			inventory,
			CharacterAppearanceItemTypes.Makeup,
			CharacterAppearanceItemCodes.Makeup,
			makeupRepository.GetAsync,
			makeupRepository.SaveAsync,
			cancellationToken);

		IReadOnlyList<InventoryItem> tattooItems = await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			CharacterAppearanceItemTypes.Tattoo,
			includeRemoved: false,
			definitionCodes: [],
			cancellationToken: cancellationToken);
		List<CharacterAppearanceItemTattoo> tattoos = [];
		foreach (InventoryItem tattooItem in tattooItems)
		{
			tattoos.Add(await tattooRepository.GetAsync(
				tattooItem.Id,
				cancellationToken));
		}

		return new CharacterAppearanceItems(
			beard,
			blush,
			eyebrow,
			hair,
			lipstick,
			makeup,
			tattoos);
	}

	private async Task<TItem> GetSingleAsync<TItem>(
		InventoryAggregate inventory,
		InventoryItemType type,
		string definitionCode,
		Func<ItemInstanceId, CancellationToken, Task<TItem>> getTypedItemAsync,
		Func<TItem, CancellationToken, Task<TItem>> saveTypedItemAsync,
		CancellationToken cancellationToken)
		where TItem : CharacterAppearanceItem, ICharacterAppearanceItem<TItem>
	{
		InventoryItem? item = (await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			type,
			includeRemoved: false,
			definitionCodes: [definitionCode],
			cancellationToken: cancellationToken))
			.SingleOrDefault();

		item ??= (await inventoryItemCreateUseCase.ExecuteAsync(
			new InventoryItemCreateParameters(
				inventory,
				definitionCode,
				1,
				new InventoryOperationContext(
						CharacterInventoryOperationCodes.CreationSourceType,
					inventory.Id.OwnerId,
						CharacterInventoryOperationCodes.ActorType,
					inventory.Id.OwnerId)),
			cancellationToken)).Value;

		try
		{
			return await getTypedItemAsync(item.Id, cancellationToken);
		}
		catch (CharacterAppearanceItemRequiredException)
		{
			return await saveTypedItemAsync(
				TItem.CreateDefault(item),
				cancellationToken);
		}
	}
}
