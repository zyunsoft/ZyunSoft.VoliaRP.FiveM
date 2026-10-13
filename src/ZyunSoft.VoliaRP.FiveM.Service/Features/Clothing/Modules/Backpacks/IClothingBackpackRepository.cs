using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks;

/// <summary>Зберігає рюкзаки та їхні визначення.</summary>
public interface IClothingBackpackRepository
{
	/// <summary>Відновлює рюкзак і все його вкладене дерево предметів.</summary>
	Task<ClothingBackpack?> FindByIdAsync(Guid id, int quantity, CancellationToken cancellationToken = default);

	/// <summary>Знаходить спільний шаблон і початковий тип рюкзака за кодом.</summary>
	Task<ClothingBackpackDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default);

	/// <summary>Створює рюкзак або зберігає його підвищений тип.</summary>
	Task SaveAsync(ClothingBackpack backpack, CancellationToken cancellationToken = default);

	/// <summary>Зберігає інвентар та пов'язану операцію історії.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
