using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Resolvers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.UseCases.Create;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Operations.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add;

/// <summary>
/// Додає нове tattoo до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooAddUseCase(
	CharacterAppearanceInventoryResolver appearanceInventoryResolver,
	InventoryItemCreateUseCase inventoryItemCreateUseCase,
	CharacterAppearanceItemTattooRepository tattooRepository,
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
		Inventory inventory = await appearanceInventoryResolver.ResolveAsync(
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
				inventory,
				parameters.DefinitionCode,
				1,
				parameters.OperationContext),
			cancellationToken);

		InventoryItem item = result.Value;
		if (item.Data.Definition.Type != CharacterAppearanceItemTypes.Tattoo)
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
			definition,
			instance);

		_ = await tattooRepository.SaveAsync(tattoo, cancellationToken);

		return new InventoryOperationResult<CharacterAppearanceItemTattoo>(
			tattoo,
			result.OperationId);
	}
}
