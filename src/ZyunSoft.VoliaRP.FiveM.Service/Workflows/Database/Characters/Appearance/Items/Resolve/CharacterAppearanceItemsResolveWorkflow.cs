using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Beard;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Blush;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Eyebrow;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Lipstick;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Makeup;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Resolve;

/// <summary>
/// Завантажує або створює дефолтні typed-предмети зовнішності персонажа одним агрегатом.
/// </summary>
public sealed class CharacterAppearanceItemsResolveWorkflow(
	InventoryResolveCommand inventoryResolveCommand,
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
	: CharacterAppearanceWorkflow(inventoryResolveCommand)
{
	public Task<CharacterAppearanceItems> ExecuteAsync(
		CharacterAppearanceItemsResolveParameters parameters,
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
		CharacterAppearanceItemsResolveParameters parameters,
		CancellationToken cancellationToken)
	{
		Inventory inventory = await ResolveAppearanceInventoryAsync(
			parameters.CharacterId,
			createIfMissing: true,
			cancellationToken);

		CharacterAppearanceItemBeard beard = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterBeard,
			InventoryItemCode.CharacterAppearanceItemBeard,
			beardRepository.GetAsync,
			beardRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemBlush blush = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterBlush,
			InventoryItemCode.CharacterAppearanceItemBlush,
			blushRepository.GetAsync,
			blushRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemEyebrow eyebrow = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterEyebrow,
			InventoryItemCode.CharacterAppearanceItemEyebrow,
			eyebrowRepository.GetAsync,
			eyebrowRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemHair hair = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterHair,
			InventoryItemCode.CharacterAppearanceItemHair,
			hairRepository.GetAsync,
			hairRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemLipstick lipstick = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterLipstick,
			InventoryItemCode.CharacterAppearanceItemLipstick,
			lipstickRepository.GetAsync,
			lipstickRepository.SaveAsync,
			cancellationToken);
		CharacterAppearanceItemMakeup makeup = await GetSingleAsync(
			inventory,
			InventoryItemType.CharacterMakeup,
			InventoryItemCode.CharacterAppearanceItemMakeup,
			makeupRepository.GetAsync,
			makeupRepository.SaveAsync,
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
		Inventory inventory,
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
					InventoryOperationSourceType.CharacterCreation,
					inventory.Id.OwnerId,
					InventoryOperationActorType.Character,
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
