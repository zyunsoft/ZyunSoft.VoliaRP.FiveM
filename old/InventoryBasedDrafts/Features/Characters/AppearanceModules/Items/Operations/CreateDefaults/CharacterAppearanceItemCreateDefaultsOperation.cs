using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Common.Factor;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data.Overlay;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.Equip;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.CreateDefaults;

/// <summary>
/// Створює та екіпірує початкові предмети зовнішності нового персонажа.
/// </summary>
public sealed class CharacterAppearanceItemCreateDefaultsOperation
{
	private readonly CharacterAppearanceItemEquipmentPolicy equipmentPolicy;
	private readonly CharacterAppearanceItemCreateOperation itemCreateOperation;
	private readonly CharacterAppearanceItemEquipOperation itemEquipOperation;
	private readonly IUnitOfWork unitOfWork;

	internal CharacterAppearanceItemCreateDefaultsOperation(
		CharacterAppearanceItemEquipmentPolicy equipmentPolicy,
		CharacterAppearanceItemCreateOperation itemCreateOperation,
		CharacterAppearanceItemEquipOperation itemEquipOperation,
		IUnitOfWork unitOfWork)
	{
		ArgumentNullException.ThrowIfNull(equipmentPolicy);
		ArgumentNullException.ThrowIfNull(itemCreateOperation);
		ArgumentNullException.ThrowIfNull(itemEquipOperation);
		ArgumentNullException.ThrowIfNull(unitOfWork);
		this.equipmentPolicy = equipmentPolicy;
		this.itemCreateOperation = itemCreateOperation;
		this.itemEquipOperation = itemEquipOperation;
		this.unitOfWork = unitOfWork;
	}

	/// <summary>
	/// Зберігає повний набір початкових параметрів зовнішності в предметах інвентаря.
	/// </summary>
	public Task ExecuteAsync(
		InventoryItemId characterId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryAddress storage = equipmentPolicy.GetStorageAddress(characterId);
			CharacterAppearanceItemCollectionCode collection = new(CharacterAppearanceItemCollectionCodes.Base);
			CharacterAppearanceItemIndex zeroIndex = new(0);
			CharacterAppearanceItemColor zeroColor = new(0);
			CharacterAppearanceFactor zeroFactor = CharacterAppearanceFactor.Zero;

			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Hair),
				new CharacterAppearanceHairItemData(collection, zeroIndex, zeroIndex, zeroColor, zeroColor),
				storage,
				context,
				transactionCancellationToken);
			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Beard),
				new CharacterAppearanceOverlayItemData(collection, zeroIndex, zeroColor, zeroFactor),
				storage,
				context,
				transactionCancellationToken);
			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Eyebrow),
				new CharacterAppearanceOverlayItemData(collection, zeroIndex, zeroColor, zeroFactor),
				storage,
				context,
				transactionCancellationToken);
			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Makeup),
				new CharacterAppearanceOverlayItemData(collection, zeroIndex, zeroColor, zeroFactor),
				storage,
				context,
				transactionCancellationToken);
			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Blush),
				new CharacterAppearanceOverlayItemData(collection, zeroIndex, zeroColor, zeroFactor),
				storage,
				context,
				transactionCancellationToken);
			await CreateAndEquipAsync(
				characterId,
				new(InventoryCodeValues.Items.CharacterAppearance.Lipstick),
				new CharacterAppearanceOverlayItemData(collection, zeroIndex, zeroColor, zeroFactor),
				storage,
				context,
				transactionCancellationToken);
		}, cancellationToken);
	}

	private async Task CreateAndEquipAsync(
		InventoryItemId characterId,
		InventoryItemType itemType,
		CharacterAppearanceItemData data,
		InventoryAddress storage,
		InventoryOperationContext context,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceItem item = await itemCreateOperation.ExecuteAsync(
			itemType,
			data,
			storage,
			slot: null,
			context,
			cancellationToken);
		await itemEquipOperation.ExecuteAsync(characterId, item.Id, context, cancellationToken);
	}
}
