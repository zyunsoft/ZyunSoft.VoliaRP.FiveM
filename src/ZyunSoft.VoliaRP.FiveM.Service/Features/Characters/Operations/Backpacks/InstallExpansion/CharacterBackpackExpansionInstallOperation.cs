using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.InstallExpansion;

/// <summary>Встановлює предмет розширення з кишені персонажа в його рюкзак.</summary>
public sealed class CharacterBackpackExpansionInstallOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Установлює наступний рівень або замінює попередній предметом наступного рівня.</summary>
	public Task ExecuteAsync(
		Character character,
		int expansionItemPocketSlot,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async token =>
		{
			Backpack backpack = character.GetBackpack()
				?? throw new InventorySlotUnavailableException();
			IReadOnlyList<InventoryOperationItemChange> changes =
				character.InstallBackpackExpansionFromPocket(expansionItemPocketSlot);
			await characterRepository.SaveInventoryAsync(
				character,
				[character, backpack],
				context,
				changes,
				token);
		}, cancellationToken);
	}
}
