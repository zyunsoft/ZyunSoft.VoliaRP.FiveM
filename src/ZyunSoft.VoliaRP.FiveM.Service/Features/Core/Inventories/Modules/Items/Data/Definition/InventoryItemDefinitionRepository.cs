namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;

/// <summary>
/// Надає визначення предметів за ідентифікатором або типом.
/// </summary>
public abstract class InventoryItemDefinitionRepository
{
	public abstract Task<InventoryItemDefinition> GetAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default);

	public abstract Task<InventoryItemDefinition> GetUniqueByTypeAsync(
		InventoryItemType type,
		CancellationToken cancellationToken = default);
}
