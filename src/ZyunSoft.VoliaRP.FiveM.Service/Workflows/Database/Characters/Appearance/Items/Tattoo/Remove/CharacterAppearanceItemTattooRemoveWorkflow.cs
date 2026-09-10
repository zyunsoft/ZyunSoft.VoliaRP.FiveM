using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Remove;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Remove;

/// <summary>
/// Видаляє tattoo-предмет з appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooRemoveWorkflow(
	InventoryResolveCommand inventoryResolveCommand,
	InventoryItemResolveCommand inventoryItemResolveCommand,
	InventoryItemRemoveUseCase inventoryItemRemoveUseCase,
	CharacterAppearanceItemTattooRepository tattooRepository,
	IUnitOfWork unitOfWork)
	: CharacterAppearanceWorkflow(inventoryResolveCommand)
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
		Inventory inventory = await ResolveAppearanceInventoryAsync(
			parameters.CharacterId,
			createIfMissing: false,
			cancellationToken);
		InventoryItem item = await inventoryItemResolveCommand.ExecuteAsync(
			parameters.ItemInstanceId,
			includeRemoved: false,
			cancellationToken);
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
