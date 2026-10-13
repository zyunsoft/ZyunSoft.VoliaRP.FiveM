using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Зберігає рюкзаки та їхні визначення.</summary>
public interface IBackpackRepository
{
	/// <summary>Відновлює рюкзак і все його вкладене дерево предметів.</summary>
	Task<Backpack?> FindByIdAsync(Guid id, int quantity, CancellationToken cancellationToken = default);

	/// <summary>Повертає визначення рюкзака за кодом каталогу.</summary>
	Task<BackpackDefinition?> FindDefinitionAsync(CatalogCode code, CancellationToken cancellationToken = default);

	/// <summary>Зберігає код і визначення рюкзака.</summary>
	Task SaveAsync(Backpack backpack, CancellationToken cancellationToken = default);

	/// <summary>Зберігає інвентар та пов'язану операцію історії.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
