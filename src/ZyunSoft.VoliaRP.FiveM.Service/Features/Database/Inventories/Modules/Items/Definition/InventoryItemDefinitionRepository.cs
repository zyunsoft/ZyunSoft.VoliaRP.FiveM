using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition;

/// <summary>
/// Репозиторій каталожних визначень предметів.
/// </summary>
public abstract class InventoryItemDefinitionRepository
{
	public abstract Task<InventoryItemDefinition?> FindByIdAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemDefinition?> FindByCodeAsync(
		string code,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemDefinition> SaveAsync(
		InventoryItemDefinition definition,
		CancellationToken cancellationToken = default);
}
