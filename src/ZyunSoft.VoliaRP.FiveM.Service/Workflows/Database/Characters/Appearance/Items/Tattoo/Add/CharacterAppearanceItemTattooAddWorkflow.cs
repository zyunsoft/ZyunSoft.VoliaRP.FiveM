using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Tattoo.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.UseCases.Items.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Add;

/// <summary>
/// Додає нове tattoo до appearance-інвентаря персонажа.
/// </summary>
public sealed class CharacterAppearanceItemTattooAddWorkflow(
	InventoryResolveCommand inventoryResolveCommand,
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
		Inventory inventory = await inventoryResolveCommand.ExecuteAsync(
			parameters.AppearanceInventoryId,
			createIfMissing: true,
			cancellationToken);

		if (parameters.AppearanceItems.Tattoos.Any(tattoo =>
			tattoo.Definition.CollectionCode == parameters.CollectionCode
			&& tattoo.Definition.OverlayId == parameters.OverlayId))
		{
			throw new CharacterAppearanceItemTattooAlreadyAppliedException();
		}

		InventoryOperationResult<InventoryItem> result = await inventoryItemCreateUseCase.ExecuteAsync(
			new InventoryItemCreateParameters(
				inventory,
				parameters.DefinitionCode,
				1,
				parameters.SourceType,
				parameters.SourceId,
				parameters.ActorType,
				parameters.ActorId),
			cancellationToken);

		InventoryItem item = result.Value;
		if (item.Data.Definition.Type != InventoryItemType.CharacterTattoo)
		{
			throw new CharacterAppearanceItemTattooDefinitionInvalidException();
		}

		CharacterAppearanceItemTattoo tattoo = new(
			new CharacterAppearanceItemTattooDefinition(
				item.Data.Definition.Id,
				parameters.CollectionCode,
				parameters.Zone,
				parameters.OverlayId),
			new CharacterAppearanceItemTattooInstance(
				item.Id,
				parameters.Color,
				parameters.Opacity));

		_ = await tattooRepository.SaveAsync(tattoo, cancellationToken);

		return new InventoryOperationResult<CharacterAppearanceItemTattoo>(
			tattoo,
			result.OperationId);
	}
}
