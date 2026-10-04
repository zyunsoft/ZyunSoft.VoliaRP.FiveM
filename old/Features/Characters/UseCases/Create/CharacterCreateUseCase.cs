using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Operations.Create;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.Create;

/// <summary>
/// Створює базовий предмет і дані персонажа в одній транзакції.
/// </summary>
public sealed class CharacterCreateUseCase(
	InventoryItemCreateOperation createItem,
	InventoryItemDefinitionRepository itemDefinitionRepository,
	CharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	public Task<Character> ExecuteAsync(
		CharacterCreateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryItemDefinition definition = await itemDefinitionRepository.GetUniqueByTypeAsync(
				Character.ItemType,
				transactionCancellationToken);
			InventoryItem item = (await createItem.ExecuteAsync(
				new InventoryItemCreateParameters(
					parameters.Inventory.Id,
					definition.Id,
					1,
					parameters.OperationContext),
				transactionCancellationToken)).Value;

			return await characterRepository.SaveAsync(
				Character.Create(item),
				transactionCancellationToken);
		}, cancellationToken);
	}
}
