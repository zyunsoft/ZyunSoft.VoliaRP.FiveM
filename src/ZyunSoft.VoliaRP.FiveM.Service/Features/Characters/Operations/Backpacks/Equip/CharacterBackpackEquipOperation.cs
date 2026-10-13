using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.Equip;

/// <summary>Екіпірує рюкзак персонажа з його кишені.</summary>
public sealed class CharacterBackpackEquipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Міняє місцями вдягнений рюкзак і вибраний предмет у кишені.</summary>
	public Task ExecuteAsync(
		Character character,
		int backpackPocketSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			IReadOnlyList<InventoryOperationItemChange> changes =
				character.EquipBackpackFromPocket(backpackPocketSlot);
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				changes,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
