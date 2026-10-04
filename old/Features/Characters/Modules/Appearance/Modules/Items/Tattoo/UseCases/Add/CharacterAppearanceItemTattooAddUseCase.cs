using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Inventories.Modules.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add;

/// <summary>
/// Додає нове tattoo до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooAddUseCase(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemCreateOperation inventoryItemCreateUseCase,
	CharacterAppearanceItemTattooRepository tattooRepository,
	CharacterAppearanceItemHistoryRepository historyRepository,
	IUnitOfWork unitOfWork)
{
	public Task<InventoryOperationResult<CharacterAppearanceItemTattoo>> ExecuteAsync(
		CharacterAppearanceItemTattooAddParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);

		return unitOfWork.ExecuteAsync(
			transactionCancellationToken => AddAsync(
				parameters,
				transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryOperationResult<CharacterAppearanceItemTattoo>> AddAsync(
		CharacterAppearanceItemTattooAddParameters parameters,
		CancellationToken cancellationToken)
	{
		CharacterAppearanceInventory inventory = await appearanceInventoryResolver.ResolveAsync(
			parameters.CharacterId,
			createIfMissing: true,
			cancellationToken);

		if (parameters.AppearanceItems.Tattoos.Any(tattoo =>
			tattoo.Definition.CollectionCode == parameters.Definition.CollectionCode
			&& tattoo.Definition.OverlayId == parameters.Definition.OverlayId))
		{
			throw new CharacterAppearanceItemTattooAlreadyAppliedException();
		}

		InventoryOperationResult<InventoryItem> result = await inventoryItemCreateUseCase.ExecuteAsync(
			new InventoryItemCreateParameters(
				inventory.Id,
				parameters.Definition.ItemDefinitionId,
				1,
				parameters.OperationContext),
			cancellationToken);

		InventoryItem item = result.Value;
		if (item.Data.Definition.Type != CharacterAppearanceItemTattoo.ItemType)
		{
			throw new CharacterAppearanceItemTattooDefinitionInvalidException();
		}

		CharacterAppearanceItemTattooDefinition definition = parameters.Definition with
		{
			ItemDefinitionId = item.Data.Definition.Id
		};
		CharacterAppearanceItemTattooInstance instance = parameters.Instance with
		{
			ItemInstanceId = item.Id
		};
		CharacterAppearanceItemTattoo tattoo = new(
			item,
			definition,
			instance);

		CharacterAppearanceItemTattoo savedTattoo = await tattooRepository.SaveAsync(
			tattoo,
			cancellationToken);
		await historyRepository.AppendAsync(
			result.OperationId ?? throw new InvalidOperationException("Операція створення не повернула ідентифікатор."),
			null,
			savedTattoo,
			cancellationToken);

		return new InventoryOperationResult<CharacterAppearanceItemTattoo>(
			savedTattoo,
			result.OperationId);
	}
}
