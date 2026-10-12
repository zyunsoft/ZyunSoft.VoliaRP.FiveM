using ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;

/// <summary>
/// Зберігає окремі каталоги одягу, розділені за категорією та GTA-колекцією.
/// </summary>
public interface IClothingCatalogRepository
{
	/// <summary>Повертає сторінку елементів вказаного каталогу.</summary>
	Task<Page<ClothingCatalogOption>> FindAsync(
		ClothingCatalogQuery query,
		CancellationToken cancellationToken = default);

	/// <summary>Знаходить активний елемент за категорією, колекцією та кодом.</summary>
	Task<ClothingCatalogOption?> FindByCodeAsync(
		ClothingCatalogType type,
		ClothingCatalogCollectionCode collectionCode,
		string code,
		CancellationToken cancellationToken = default);

	/// <summary>Повертає записи каталогу за набором ключів, включно з вимкненими позиціями.</summary>
	Task<IReadOnlyList<ClothingCatalogOption>> FindByKeysAsync(
		IReadOnlyCollection<ClothingCatalogKey> keys,
		CancellationToken cancellationToken = default);

	/// <summary>Додає або оновлює елемент у відповідному каталозі.</summary>
	Task SaveAsync(
		ClothingCatalogOption option,
		CancellationToken cancellationToken = default);
}
