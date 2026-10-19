using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.EquippedItems;

/// <summary>Екіпірує предмет із кишені або слота швидкого доступу персонажа.</summary>
public sealed class CharacterEquippedItemEquipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Екіпірує предмет і зберігає його слот повернення разом зі зміною інвентаря.</summary>
	public Task ExecuteAsync(
		Character character,
		int sourceSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			IReadOnlyList<InventoryOperationItemChange> changes = character.EquipItemFromSlot(sourceSlot);
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				changes,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
