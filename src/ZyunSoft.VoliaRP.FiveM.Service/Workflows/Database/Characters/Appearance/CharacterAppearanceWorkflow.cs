using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Commands.Resolve;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance;

/// <summary>
/// Базовий workflow для роботи з appearance-інвентарем персонажа.
/// </summary>
public abstract class CharacterAppearanceWorkflow(
	InventoryResolveCommand inventoryResolveCommand)
{
	protected Task<Inventory> ResolveAppearanceInventoryAsync(
		ItemInstanceId characterId,
		bool createIfMissing,
		CancellationToken cancellationToken)
	{
		InventoryId inventoryId = new(
			InventoryOwnerType.Character,
			characterId.Value,
			InventoryType.Appearance);

		return inventoryResolveCommand.ExecuteAsync(
			inventoryId,
			createIfMissing,
			cancellationToken);
	}
}
