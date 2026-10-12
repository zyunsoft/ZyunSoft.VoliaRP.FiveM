using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits;

/// <summary>
/// Зберігає властивості предметів-комплектів одягу.
/// </summary>
public interface IOutfitRepository
{
	/// <summary>
	/// Повертає outfit за ідентифікатором предмета.
	/// </summary>
	Task<Outfit?> FindAsync(
		InventoryItemId itemId,
		CancellationToken cancellationToken = default);

	/// <summary>
	/// Зберігає властивості outfit-предмета.
	/// </summary>
	Task SaveAsync(
		Outfit outfit,
		CancellationToken cancellationToken = default);
}
