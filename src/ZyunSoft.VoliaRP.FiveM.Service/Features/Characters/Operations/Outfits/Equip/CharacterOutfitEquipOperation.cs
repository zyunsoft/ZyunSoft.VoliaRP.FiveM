using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Outfits.Equip;

/// <summary>Екіпірує аутфіт персонажа з однієї з його кишень.</summary>
public sealed class CharacterOutfitEquipOperation(
	IUserRepository userRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Міняє місцями активний аутфіт і вибраний аутфіт у кишені.</summary>
	public Task ExecuteAsync(
		User user,
		int characterSlot,
		int outfitPocketSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = user.GetItem(characterSlot) as Character
				?? throw new CharacterNotFoundException();
			IReadOnlyList<InventoryOperationItemChange> changes = character.EquipOutfitFromPocket(outfitPocketSlot);
			await userRepository.SaveInventoryAsync(
				user,
				[character],
				context,
				changes,
				transactionCancellationToken);
		}, cancellationToken);
	}
}
