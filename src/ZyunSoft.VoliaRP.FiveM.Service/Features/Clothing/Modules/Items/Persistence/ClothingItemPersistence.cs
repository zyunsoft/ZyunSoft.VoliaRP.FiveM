using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Repositories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence;

/// <summary>PostgreSQL-збереження посилань предметів одягу на каталоги.</summary>
internal sealed class ClothingItemPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	ClothingCatalogTypeRegistry typeRegistry)
	: PostgreSqlPersistenceBase(dataSource, transaction), IClothingItemRepository
{
	private const string FindByIdsSql = """
		SELECT item_id AS ItemId, catalog_type AS CatalogType,
			collection_code AS CollectionCode, catalog_code AS CatalogCode,
			variation_code AS VariationCode
		FROM clothing_items
		WHERE item_id = ANY(@ItemIds);
		""";

	private const string SaveSql = """
		INSERT INTO clothing_items (
			item_id, catalog_type, collection_code, catalog_code, variation_code
		)
		VALUES (@ItemId, @CatalogType, @CollectionCode, @CatalogCode, @VariationCode)
		ON CONFLICT (item_id)
		DO UPDATE SET
			catalog_type = EXCLUDED.catalog_type,
			collection_code = EXCLUDED.collection_code,
			catalog_code = EXCLUDED.catalog_code,
			variation_code = EXCLUDED.variation_code;
		""";

	public async Task<IReadOnlyList<ClothingItem>> FindByIdsAsync(
		IReadOnlyCollection<InventoryItemId> itemIds,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(itemIds);
		long[] ids = [.. itemIds.Select(static itemId => itemId.Value).Distinct()];
		if (ids.Length == 0)
		{
			return [];
		}

		IReadOnlyList<ClothingItemModel> models = await QueryManyAsync<ClothingItemModel>(
			FindByIdsSql,
			new { ItemIds = ids },
			cancellationToken);

		return [.. models.Select(model => model.ToDomain(typeRegistry))];
	}

	public Task SaveAsync(
		ClothingItem item,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(item);
		ClothingItemModel model = ClothingItemModel.FromDomain(item);
		return ExecuteCommandAsync(SaveSql, model, cancellationToken);
	}
}
