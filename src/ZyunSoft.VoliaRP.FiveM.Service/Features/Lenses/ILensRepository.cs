using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses;

/// <summary>Зберігає визначення та екземпляри лінз персонажів.</summary>
public interface ILensRepository
{
	/// <summary>Відновлює екземпляр лінзи з даних інвентаря.</summary>
	Task<Lens?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default);

	/// <summary>Знаходить визначення лінзи за каталожним кодом.</summary>
	Task<Data.LensDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає дані екземпляра лінзи.</summary>
	Task SaveAsync(Lens lens, CancellationToken cancellationToken = default);

	/// <summary>Зберігає інвентар і історію його зміни.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
