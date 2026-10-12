using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;

/// <summary>Зберігає дані предметів одягу.</summary>
public interface IClothingItemRepository
{
	/// <summary>Відновлює предмет одягу за ідентифікатором і кількістю зі спільного інвентаря.</summary>
	Task<ClothingItem?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default);

	/// <summary>Знаходить спільні правила та тип одягу за кодом предмета.</summary>
	Task<ClothingItemDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає код предмета одягу.</summary>
	Task SaveAsync(ClothingItem item, CancellationToken cancellationToken = default);

	/// <summary>Зберігає дерево інвентаря та історію операції з предметом.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
