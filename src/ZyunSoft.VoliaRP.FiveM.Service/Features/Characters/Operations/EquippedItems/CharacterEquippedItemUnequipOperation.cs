using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.EquippedItems;

/// <summary>Знімає предмет зі спеціального слота персонажа.</summary>
public sealed class CharacterEquippedItemUnequipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Знімає предмет та атомарно зберігає його переміщення і попередню кишеню.</summary>
	public Task ExecuteAsync(
		Character character,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryOperationItemChange change = character.UnequipEquippedItem();
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				[change],
				transactionCancellationToken);
		}, cancellationToken);
	}
}
