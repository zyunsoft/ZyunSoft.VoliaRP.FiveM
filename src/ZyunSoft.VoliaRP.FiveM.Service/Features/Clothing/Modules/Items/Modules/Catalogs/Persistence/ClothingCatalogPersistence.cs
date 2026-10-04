using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Pagination;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Persistence;

/// <summary>PostgreSQL-збереження каталогів одягу.</summary>
internal sealed class ClothingCatalogPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	ClothingCatalogTypeRegistry typeRegistry)
	: PostgreSqlPersistenceBase(dataSource, transaction), IClothingCatalogRepository
{
	private const string FindSql = """
		SELECT id AS Id, type AS Type, code AS Code, name AS Name,
			collection_code AS CollectionCode, data::text AS DataJson, is_enabled AS IsEnabled
		FROM clothing_catalog_options
		WHERE type = @Type AND is_enabled = TRUE
			AND (@Cursor IS NULL OR id > @Cursor)
			AND (@CollectionCode IS NULL OR collection_code = @CollectionCode)
		ORDER BY id
		LIMIT @Take;
		""";

	private const string FindByCodeSql = """
		SELECT id AS Id, type AS Type, code AS Code, name AS Name,
			collection_code AS CollectionCode, data::text AS DataJson, is_enabled AS IsEnabled
		FROM clothing_catalog_options
		WHERE type = @Type AND collection_code = @CollectionCode
			AND code = @Code AND is_enabled = TRUE;
		""";

	private const string FindByKeysSql = """
		WITH requested AS (
			SELECT *
			FROM unnest(@Types::smallint[], @CollectionCodes::text[], @Codes::text[])
				AS requested_item(type, collection_code, code)
		)
		SELECT catalog_option.id AS Id, catalog_option.type AS Type, catalog_option.code AS Code,
			catalog_option.name AS Name, catalog_option.collection_code AS CollectionCode,
			catalog_option.data::text AS DataJson, catalog_option.is_enabled AS IsEnabled
		FROM clothing_catalog_options catalog_option
		INNER JOIN requested requested_item USING (type, collection_code, code);
		""";

	private const string SaveSql = """
		INSERT INTO clothing_catalog_options (
			type, code, name, collection_code, data, is_enabled
		)
		VALUES (@Type, @Code, @Name, @CollectionCode, CAST(@DataJson AS jsonb), @IsEnabled)
		ON CONFLICT (type, collection_code, code)
		DO UPDATE SET name = EXCLUDED.name, data = EXCLUDED.data, is_enabled = EXCLUDED.is_enabled;
		""";

	public async Task<Page<ClothingCatalogOption>> FindAsync(
		ClothingCatalogQuery query,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(query);
		IReadOnlyList<ClothingCatalogModel> models = await QueryManyAsync<ClothingCatalogModel>(
			FindSql,
			new
			{
				Type = query.Type.Value,
				query.Page.Cursor,
				CollectionCode = query.CollectionCode?.Value,
				Take = query.Page.Limit + 1
			},
			cancellationToken);
		var hasMore = models.Count > query.Page.Limit;
		ClothingCatalogModel[] page = [.. models.Take(query.Page.Limit)];
		return new Page<ClothingCatalogOption>(
			[.. page.Select(model => model.ToDomain(typeRegistry))],
			hasMore ? page[^1].Id : null);
	}

	public async Task<ClothingCatalogOption?> FindByCodeAsync(
		ClothingCatalogType type,
		ClothingCatalogCollectionCode collectionCode,
		string code,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);
		var parameters = new
		{
			Type = type.Value,
			CollectionCode = collectionCode.Value,
			Code = code.Trim()
		};
		ClothingCatalogModel? model = await QuerySingleOrDefaultAsync<ClothingCatalogModel>(
			FindByCodeSql,
			parameters,
			cancellationToken);
		return model?.ToDomain(typeRegistry);
	}

	public async Task<IReadOnlyList<ClothingCatalogOption>> FindByKeysAsync(
		IReadOnlyCollection<ClothingCatalogKey> keys,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(keys);
		if (keys.Count == 0)
		{
			return [];
		}

		ClothingCatalogKey[] distinctKeys = [.. keys.Distinct()];
		var parameters = new
		{
			Types = distinctKeys.Select(static key => key.Type.Value).ToArray(),
			CollectionCodes = distinctKeys.Select(static key => key.CollectionCode.Value).ToArray(),
			Codes = distinctKeys.Select(static key => key.Code).ToArray()
		};
		IReadOnlyList<ClothingCatalogModel> models = await QueryManyAsync<ClothingCatalogModel>(
			FindByKeysSql,
			parameters,
			cancellationToken);

		return [.. models.Select(model => model.ToDomain(typeRegistry))];
	}

	public Task SaveAsync(
		ClothingCatalogOption option,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(option);
		ClothingCatalogModel model = ClothingCatalogModel.FromDomain(option);
		return ExecuteCommandAsync(SaveSql, model, cancellationToken);
	}
}
