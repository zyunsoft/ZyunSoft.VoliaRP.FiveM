using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition;

/// <summary>
/// Репозиторій каталожних визначень предметів.
/// </summary>
public abstract class ItemDefinitionRepository
{
	public abstract Task<ItemDefinition?> FindByIdAsync(
		ItemDefinitionId id,
		CancellationToken cancellationToken = default);

	public abstract Task<ItemDefinition?> FindByCodeAsync(
		string code,
		CancellationToken cancellationToken = default);

	public abstract Task<ItemDefinition> SaveAsync(
		ItemDefinition definition,
		CancellationToken cancellationToken = default);
}
