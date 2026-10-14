using ZyunSoft.VoliaRP.FiveM.Service.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Lenses.Unequip;

/// <summary>Знімає лінзу персонажа та повертає її у кишеню.</summary>
public sealed class CharacterLensUnequipOperation(
	ICharacterRepository characterRepository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Кладе вдягнену лінзу у першу вільну кишеню.</summary>
	public Task ExecuteAsync(
		Character character,
		InventoryOperationContext context,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		return unitOfWork.ExecuteAsync(async transactionCancellationToken =>
		{
			InventoryOperationItemChange change = character.UnequipLensToPocket();
			await characterRepository.SaveInventoryAsync(
				character,
				[character],
				context,
				[change],
				transactionCancellationToken);
		}, cancellationToken);
	}
}
