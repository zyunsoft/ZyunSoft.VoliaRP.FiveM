using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

/// <summary>Зберігає аутфіти та їхні зміни в дереві інвентарів.</summary>
public interface IClothingOutfitRepository
{
	/// <summary>Знаходить аутфіт і відновлює його предмети одягу.</summary>
	Task<ClothingOutfit?> FindByIdAsync(Guid id, CancellationToken cancellationToken = default);

	/// <summary>Зберігає назву аутфіта.</summary>
	Task SaveAsync(ClothingOutfit outfit, CancellationToken cancellationToken = default);

	/// <summary>Зберігає змінене дерево інвентаря та історію операції.</summary>
	Task SaveInventoryAsync(
		Inventory inventory,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default);
}
