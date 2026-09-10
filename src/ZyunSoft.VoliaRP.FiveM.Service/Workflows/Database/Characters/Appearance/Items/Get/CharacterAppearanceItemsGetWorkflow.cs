using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Get;

/// <summary>
/// Завантажує або створює дефолтні typed-предмети зовнішності персонажа одним агрегатом.
/// </summary>
public sealed class CharacterAppearanceItemsGetWorkflow(
	InventoryRepository inventoryRepository,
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
	public Task<CharacterAppearanceItems> ExecuteAsync(
		CharacterAppearanceItemsGetParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => GetAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<CharacterAppearanceItems> GetAsync(
		CharacterAppearanceItemsGetParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory inventory = await inventoryRepository.GetForUpdateAsync(
			parameters.AppearanceInventoryId,
			cancellationToken);

		CharacterAppearanceItemBeard beard = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterBeard,
			InventoryItemCodes.CharacterAppearanceItemBeard,
			beardRepository.GetAsync,
			beardRepository.SaveAsync,
			parameters,
			cancellationToken);
		CharacterAppearanceItemBlush blush = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterBlush,
			InventoryItemCodes.CharacterAppearanceItemBlush,
			blushRepository.GetAsync,
			blushRepository.SaveAsync,
			parameters,
			cancellationToken);
		CharacterAppearanceItemEyebrow eyebrow = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterEyebrow,
			InventoryItemCodes.CharacterAppearanceItemEyebrow,
			eyebrowRepository.GetAsync,
			eyebrowRepository.SaveAsync,
			parameters,
			cancellationToken);
		CharacterAppearanceItemHair hair = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterHair,
			InventoryItemCodes.CharacterAppearanceItemHair,
			hairRepository.GetAsync,
			hairRepository.SaveAsync,
			parameters,
			cancellationToken);
		CharacterAppearanceItemLipstick lipstick = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterLipstick,
			InventoryItemCodes.CharacterAppearanceItemLipstick,
			lipstickRepository.GetAsync,
			lipstickRepository.SaveAsync,
			parameters,
			cancellationToken);
		CharacterAppearanceItemMakeup makeup = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterMakeup,
			InventoryItemCodes.CharacterAppearanceItemMakeup,
			makeupRepository.GetAsync,
			makeupRepository.SaveAsync,
			parameters,
			cancellationToken);

		IReadOnlyList<InventoryItem> tattooItems = await inventoryItemRepository.FindByTypeAsync(
			inventory.Id,
			InventoryItemType.CharacterTattoo,
			includeRemoved: false,
			definitionCodes: [],
			cancellationToken: cancellationToken);
		List<CharacterAppearanceItemTattoo> tattoos = [];
		foreach (InventoryItem tattooItem in tattooItems)
		{
			CharacterAppearanceItemTattoo tattoo = await tattooRepository.GetAsync(
				tattooItem.Id,
				cancellationToken);
			tattoos.Add(tattoo);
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
		Inventory inventory,
		InventoryItemType type,
		string definitionCode,
		Func<ItemInstanceId, CancellationToken, Task<TItem>> getTypedItemAsync,
		Func<TItem, CancellationToken, Task<TItem>> saveTypedItemAsync,
		CharacterAppearanceItemsGetParameters parameters,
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
				parameters.SourceType,
				parameters.SourceId,
				parameters.ActorType,
				parameters.ActorId),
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
