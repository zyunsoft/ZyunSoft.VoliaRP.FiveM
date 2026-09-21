using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases;

/// <summary>
/// Базовий use case для роботи з appearance-інвентарем персонажа.
/// </summary>
public abstract class CharacterAppearanceUseCaseBase(
	InventoryResolveCommand inventoryResolveCommand)
{
	protected Task<Inventory> ResolveAppearanceInventoryAsync(
		ItemInstanceId characterId,
		bool createIfMissing,
		CancellationToken cancellationToken)
	{
		InventoryId inventoryId = new(
			CharacterInventoryCodes.OwnerType,
			characterId.Value,
			CharacterAppearanceInventoryCodes.Type);

		return inventoryResolveCommand.ExecuteAsync(
			inventoryId,
			createIfMissing,
			cancellationToken);
	}
}
