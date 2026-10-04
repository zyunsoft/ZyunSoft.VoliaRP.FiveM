using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Policies;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations.RemoveTattoo;

/// <summary>
/// Знімає предмет зовнішності та повертає його у сховище персонажа.
/// </summary>
public sealed class CharacterAppearanceTattooRemoveOperation
{
	private readonly CharacterAppearanceItemEquipmentPolicy equipmentPolicy;
	private readonly IInventoryItemRepository inventoryItemRepository;
	private readonly InventoryItemMoveOperation inventoryItemMoveOperation;
	private readonly IUnitOfWork unitOfWork;

	internal CharacterAppearanceTattooRemoveOperation(
		CharacterAppearanceItemEquipmentPolicy equipmentPolicy,
		IInventoryItemRepository inventoryItemRepository,
		InventoryItemMoveOperation inventoryItemMoveOperation,
		IUnitOfWork unitOfWork)
	{
		ArgumentNullException.ThrowIfNull(equipmentPolicy);
		ArgumentNullException.ThrowIfNull(inventoryItemRepository);
		ArgumentNullException.ThrowIfNull(inventoryItemMoveOperation);
		ArgumentNullException.ThrowIfNull(unitOfWork);
		this.equipmentPolicy = equipmentPolicy;
		this.inventoryItemRepository = inventoryItemRepository;
		this.inventoryItemMoveOperation = inventoryItemMoveOperation;
		this.unitOfWork = unitOfWork;
	}

	/// <summary>
	/// Переміщує екіпірований предмет у сховище його персонажа.
	/// </summary>
	public Task ExecuteAsync(
		InventoryItemId characterId,
		InventoryItemId itemId,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		if (characterId.Value <= 0 || itemId.Value <= 0)
		{
			throw new InventoryItemIdInvalidException();
		}

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemPlacement placement = await inventoryItemRepository.FindPlacementAsync(
				itemId,
				transactionCancellationToken)
				?? throw new InventoryItemNotPlacedException();
			equipmentPolicy.EnsureTattooEquippedOnCharacter(placement, characterId);

			await inventoryItemMoveOperation.ExecuteAsync(
				itemId,
				equipmentPolicy.GetStorageAddress(characterId),
				null,
				context,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
