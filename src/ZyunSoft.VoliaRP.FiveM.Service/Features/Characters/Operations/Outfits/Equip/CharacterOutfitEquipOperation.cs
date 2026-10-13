using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip;

/// <summary>Екіпірує аутфіт персонажа з однієї з його кишень.</summary>
public sealed class CharacterOutfitEquipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Міняє місцями активний аутфіт і вибраний аутфіт у кишені.</summary>
	public Task ExecuteAsync(
		Character character,
		int outfitPocketSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			IReadOnlyList<InventoryOperationItemChange> changes = character.EquipOutfitFromPocket(outfitPocketSlot);
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				changes,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
