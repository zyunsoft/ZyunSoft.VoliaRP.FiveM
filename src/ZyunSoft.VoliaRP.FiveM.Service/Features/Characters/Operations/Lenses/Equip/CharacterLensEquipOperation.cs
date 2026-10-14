using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Equip;

/// <summary>Екіпірує лінзу персонажа з однієї з його кишень.</summary>
public sealed class CharacterLensEquipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Вдягає вибрану лінзу, поміщаючи попередню у звільнену кишеню.</summary>
	public Task ExecuteAsync(
		Character character,
		int lensPocketSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			IReadOnlyList<InventoryOperationItemChange> changes = character.EquipLensFromPocket(lensPocketSlot);
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				changes,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
