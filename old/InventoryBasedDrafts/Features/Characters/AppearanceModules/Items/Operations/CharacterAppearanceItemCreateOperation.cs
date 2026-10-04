using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Definitions.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Operations;

/// <summary>
/// Створює предмет зовнішності та зберігає його GTA-параметри.
/// </summary>
public sealed class CharacterAppearanceItemCreateOperation(
	InventoryItemCreateOperation inventoryItemCreateOperation,
	ICharacterAppearanceItemRepository appearanceItemRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>
	/// Створює предмет зовнішності в указаному інвентарі.
	/// </summary>
	public Task<CharacterAppearanceItem> ExecuteAsync(
		InventoryItemType itemType,
		CharacterAppearanceItemData data,
		InventoryAddress inventory,
		InventorySlot? slot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);
		if (!CharacterAppearanceItem.IsCompatible(itemType, data))
		{
			throw new CharacterAppearanceItemDataTypeInvalidException();
		}

		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemId itemId = await inventoryItemCreateOperation.ExecuteAsync(
				itemType,
				inventory,
				slot,
				context,
				transactionCancellationToken);
			CharacterAppearanceItem item = CharacterAppearanceItem.Create(itemId, itemType, data);
			await appearanceItemRepository.SaveAsync(item, transactionCancellationToken);
			return item;
		}, cancellationToken);
	}
}
