using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Remove;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove;

/// <summary>
/// Видаляє предмет татуювання з інвентаря зовнішності персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooRemoveUseCase(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemRepository inventoryItemRepository,
	InventoryItemRemoveOperation inventoryItemRemoveUseCase,
	CharacterAppearanceItemTattooRepository tattooRepository,
	CharacterAppearanceItemHistoryRepository historyRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryOperationResult<CharacterAppearanceItemTattoo>> ExecuteAsync(
		CharacterAppearanceItemTattooRemoveParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => RemoveAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<CharacterAppearanceItemTattoo>> RemoveAsync(
		CharacterAppearanceItemTattooRemoveParameters parameters,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceInventory inventory = await appearanceInventoryResolver.ResolveAsync(
			parameters.CharacterId,
			createIfMissing: false,
			cancellationToken);
		InventoryItem item = await inventoryItemRepository.GetForUpdateAsync(
			parameters.ItemInstanceId,
			cancellationToken);
		if (item.IsRemoved)
		{
			throw new InventoryItemNotFoundException();
		}
		CharacterAppearanceItemTattoo tattoo = await tattooRepository.GetAsync(
			item.Id,
			cancellationToken);

		InventoryOperationResult<InventoryItem> result = await inventoryItemRemoveUseCase.ExecuteAsync(
			new InventoryItemRemoveParameters(
				inventory.Id,
				item.Id,
			parameters.OperationContext),
			cancellationToken);
		await historyRepository.AppendAsync(
			result.OperationId ?? throw new InvalidOperationException("Операція вилучення не повернула ідентифікатор."),
			tattoo,
			null,
			cancellationToken);

		return new InventoryOperationResult<CharacterAppearanceItemTattoo>(
			tattoo,
			result.OperationId);
	}
}
