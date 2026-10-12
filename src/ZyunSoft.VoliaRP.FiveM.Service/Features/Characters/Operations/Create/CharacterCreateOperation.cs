using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Create;

/// <summary>
/// Створює персонажа у вільній позиції користувача.
/// </summary>
public sealed class CharacterCreateOperation(
	ICharacterRepository characterRepository,
	IOutfitRepository outfitRepository,
	IUserRepository userRepository,
	IUnitOfWork unitOfWork,
	TimeProvider timeProvider)
{
	/// <summary>
	/// Створює персонажа-предмета у вибраній позиції інвентаря користувача.
	/// </summary>
	public Task<Character> ExecuteAsync(
		CharacterCreateParameters parameters,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(parameters);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			ArgumentNullException.ThrowIfNull(parameters.User);

			Character character = Character.Create(
				CharacterName.DefaultFor(parameters.Gender),
				parameters.Gender,
				timeProvider.GetUtcNow());
			Outfit outfit = new(OutfitName.Default);
			InventoryOperationItemChange characterChange = parameters.User.AddCharacter(parameters.Slot, character);
			InventoryOperationItemChange outfitChange = character.SetOutfit(outfit);
			InventoryOperationContext context = new(
				InventoryOperationTypeCodes.ItemCreation,
				new(InventoryOwnerTypeCodes.User, parameters.User.Id),
				new(InventoryOwnerTypeCodes.User, parameters.User.Id));
			await userRepository.SaveInventoryAsync(
				parameters.User,
				[parameters.User, character],
				context,
				[characterChange, outfitChange],
				transactionCancellationToken);
			await characterRepository.CreateAsync(character, transactionCancellationToken);
			await outfitRepository.SaveAsync(outfit, transactionCancellationToken);
			return character;
		}, cancellationToken);
	}
}
