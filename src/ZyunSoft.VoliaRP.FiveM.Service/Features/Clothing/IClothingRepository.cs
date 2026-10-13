using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing;

/// <summary>Зберігає дані предметів одягу.</summary>
public interface IClothingRepository
{
	/// <summary>Відновлює предмет одягу за ідентифікатором і кількістю зі спільного інвентаря.</summary>
	Task<Clothing?> FindByIdAsync(
		Guid id,
		int quantity,
		CancellationToken cancellationToken = default);

	/// <summary>Знаходить спільні правила та тип одягу за кодом предмета.</summary>
	Task<ClothingDefinition?> FindDefinitionAsync(
		CatalogCode code,
		CancellationToken cancellationToken = default);

	/// <summary>Зберігає код предмета одягу.</summary>
	Task SaveAsync(Clothing item, CancellationToken cancellationToken = default);

	/// <summary>Зберігає дерево інвентаря та історію операції з предметом.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
