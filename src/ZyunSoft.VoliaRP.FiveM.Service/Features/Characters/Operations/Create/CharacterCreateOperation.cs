using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;

/// <summary>
/// Створює персонажа у вільній позиції користувача.
/// </summary>
public sealed class CharacterCreateOperation(
	ICharacterRepository characterRepository,
	IClothingOutfitRepository outfitRepository,
	IUserRepository userRepository,
	IUnitOfWork unitOfWork,
	TimeProvider timeProvider)
{
	/// <summary>
	/// Створює персонажа-предмета у вибраній позиції інвентаря користувача.
	/// </summary>
	public Task<Character> ExecuteAsync(
		User user,
		int slot,
		CharacterGender gender,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			Character character = Character.Create(
				CharacterName.DefaultFor(gender),
				gender,
				timeProvider.GetUtcNow());
			ClothingOutfit outfit = new(ClothingOutfitName.Default);
			InventoryOperationItemChange characterChange = user.AddCharacter(slot, character);
			InventoryOperationItemChange outfitChange = character.SetOutfit(outfit);
			InventoryOperationContext context = new(
				InventoryOperationTypeCodes.ItemCreation,
				new(InventoryOwnerTypeCodes.User, user.Id),
				new(InventoryOwnerTypeCodes.User, user.Id));
			await userRepository.SaveInventoryAsync(
				user,
				[user, character],
				context,
				[characterChange, outfitChange],
				transactionCancellationToken);
			await characterRepository.CreateAsync(character, transactionCancellationToken);
			await outfitRepository.SaveAsync(outfit, transactionCancellationToken);
			return character;
		}, cancellationToken);
	}
}
