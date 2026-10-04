using System.Text.Json;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Persistence;

/// <summary>
/// PostgreSQL-збереження каталогу доступних варіантів зовнішності.
/// </summary>
internal sealed class CharacterAppearanceCatalogPersistence<TDefinition>(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction transaction,
	JsonSerializerOptions serializerOptions)
	: PostgreSqlPersistenceBase(dataSource, transaction), ICharacterAppearanceCatalogRepository<TDefinition>
	where TDefinition : CharacterAppearanceCatalogOptionDefinition
{
	private const string FindSql = """
		SELECT
			id AS Id,
			type AS Type,
			code AS Code,
			name AS Name,
			collection_code AS CollectionCode,
			data::text AS DataJson,
			is_enabled AS IsEnabled
		FROM character_appearance_catalog_options
		WHERE type = @Type
			AND is_enabled = TRUE
			AND (@Cursor IS NULL OR id > @Cursor)
			AND (@CollectionCode IS NULL OR collection_code = @CollectionCode)
		ORDER BY id
		LIMIT @Take;
		""";

	private const string SaveSql = """
		INSERT INTO character_appearance_catalog_options (
			type,
			code,
			name,
			collection_code,
			data,
			is_enabled
		)
		VALUES (
			@Type,
			@Code,
			@Name,
			@CollectionCode,
			CAST(@DataJson AS jsonb),
			@IsEnabled
		)
		ON CONFLICT (type, collection_code, code)
		DO UPDATE SET
			name = EXCLUDED.name,
			collection_code = EXCLUDED.collection_code,
			data = EXCLUDED.data,
			is_enabled = EXCLUDED.is_enabled;
		""";


	public async Task<CatalogPage<CharacterAppearanceCatalogOption<TDefinition>>> FindAsync(
		CharacterAppearanceCatalogQuery<TDefinition> query,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(query);
		IReadOnlyList<CharacterAppearanceCatalogModel> models = await QueryManyAsync<CharacterAppearanceCatalogModel>(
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
		CharacterAppearanceCatalogModel[] page = [.. models.Take(query.Page.Limit)];
		long? nextCursor = hasMore ? page[^1].Id : null;
		return new CatalogPage<CharacterAppearanceCatalogOption<TDefinition>>(
			page.Select(model => model.ToDomain(query.Type, serializerOptions)),
			nextCursor);
	}

	public Task SaveAsync(
		CharacterAppearanceCatalogOption<TDefinition> option,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(option);
		CharacterAppearanceCatalogModel model = CharacterAppearanceCatalogModel.FromDomain(option, serializerOptions);
		return ExecuteCommandAsync(SaveSql, model, cancellationToken);
	}
}
