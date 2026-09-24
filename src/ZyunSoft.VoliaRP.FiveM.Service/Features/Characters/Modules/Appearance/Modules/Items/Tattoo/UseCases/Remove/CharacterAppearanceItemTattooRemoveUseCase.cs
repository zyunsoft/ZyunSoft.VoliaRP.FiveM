using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Remove;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove;

/// <summary>
/// Видаляє tattoo-предмет з appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooRemoveUseCase(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemRepository inventoryItemRepository,
	InventoryItemRemoveUseCase inventoryItemRemoveUseCase,
	CharacterAppearanceItemTattooRepository tattooRepository,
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
		Inventory inventory = await appearanceInventoryResolver.ResolveAsync(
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
				inventory,
				item,
				CheckOwnership: true,
				parameters.OperationContext,
				parameters.SaveHistory),
			cancellationToken);

		return new InventoryOperationResult<CharacterAppearanceItemTattoo>(
			tattoo,
			result.OperationId);
	}
}
