using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Hair.Persistence;

/// <summary>
/// PostgreSQL persistence hair-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemHairPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemRepository inventoryItemRepository,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterAppearanceItemHairRepository
{
	private const string SelectSql = """
		SELECT
			definition.item_definition_id AS ItemDefinitionId,
			definition.collection_code AS CollectionCode,
			definition.drawable_id AS DrawableId,
			definition.texture_id AS TextureId,
			appearance_instance.item_instance_id AS InstanceId,
			appearance_instance.primary_color AS PrimaryColor,
			appearance_instance.highlight_color AS HighlightColor
		FROM character_hair_instances appearance_instance
		INNER JOIN inventory_item_instances inventory_item
			ON inventory_item.id = appearance_instance.item_instance_id
		INNER JOIN character_hair_definitions definition
			ON definition.item_definition_id = inventory_item.definition_id
		WHERE appearance_instance.item_instance_id = @ItemInstanceId;
		""";

	private const string SelectDefinitionSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			drawable_id AS DrawableId,
			texture_id AS TextureId
		FROM character_hair_definitions
		WHERE item_definition_id = @ItemDefinitionId;
		""";

	private const string SelectDefinitionsSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			drawable_id AS DrawableId,
			texture_id AS TextureId
		FROM character_hair_definitions
		WHERE (@Cursor IS NULL OR item_definition_id > @Cursor)
			AND (@CollectionCode IS NULL OR collection_code = @CollectionCode)
		ORDER BY item_definition_id
		LIMIT @Limit;
		""";

	private const string UpsertDefinitionSql = """
		INSERT INTO character_hair_definitions (
			item_definition_id,
			collection_code,
			drawable_id,
			texture_id
		)
		VALUES (
			@ItemDefinitionId,
			@CollectionCode,
			@DrawableId,
			@TextureId
		)
		ON CONFLICT (item_definition_id) DO UPDATE SET
			collection_code = EXCLUDED.collection_code,
			drawable_id = EXCLUDED.drawable_id,
			texture_id = EXCLUDED.texture_id;
		""";

	private const string UpsertInstanceSql = """
		INSERT INTO character_hair_instances (
			item_instance_id,
			primary_color,
			highlight_color
		)
		VALUES (
			@ItemInstanceId,
			@PrimaryColor,
			@HighlightColor
		)
		ON CONFLICT (item_instance_id) DO UPDATE SET
			primary_color = EXCLUDED.primary_color,
			highlight_color = EXCLUDED.highlight_color;
		""";

	public override async Task<CharacterAppearanceItemHairDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemHairModel? model = (await QueryModelsAsync(
			SelectDefinitionSql,
			new { ItemDefinitionId = itemDefinitionId.Value },
			cancellationToken)).SingleOrDefault() ?? throw new CharacterAppearanceItemRequiredException();
		return new CharacterAppearanceItemHairDefinition(
			new InventoryItemDefinitionId(model.ItemDefinitionId),
			new CharacterAppearanceItemCollectionCode(model.CollectionCode),
			new CharacterAppearanceItemIndex(model.DrawableId),
			new CharacterAppearanceItemIndex(model.TextureId));
	}

	public override async Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemHairDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(query);

		var pageSize = Math.Clamp(query.Limit, 1, 100);
		List<CharacterAppearanceItemHairModel> models = await QueryModelsAsync(
			SelectDefinitionsSql,
			new
			{
				Cursor = query.Cursor?.Value,
				CollectionCode = query.CollectionCode?.Value,
				Limit = pageSize + 1
			},
			cancellationToken);

		var hasNextPage = models.Count > pageSize;
		if (hasNextPage)
		{
			models.RemoveAt(pageSize);
		}

		return new CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemHairDefinition>(
			[.. models.Select(static model => new CharacterAppearanceItemHairDefinition(
				new InventoryItemDefinitionId(model.ItemDefinitionId),
				new CharacterAppearanceItemCollectionCode(model.CollectionCode),
				new CharacterAppearanceItemIndex(model.DrawableId),
				new CharacterAppearanceItemIndex(model.TextureId)))],
			hasNextPage ? new InventoryItemDefinitionId(models[^1].ItemDefinitionId) : null);
	}

	public override async Task<CharacterAppearanceItemHair> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemHairModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<CharacterAppearanceItemHairModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<CharacterAppearanceItemHairModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				cancellationToken: cancellationToken));
		}

		if (model is null)
		{
			throw new CharacterAppearanceItemRequiredException();
		}

		InventoryItem item = await inventoryItemRepository.GetAsync(itemInstanceId, cancellationToken);
		return model.ToDomain(item);
	}

	public override async Task<CharacterAppearanceItemHair> SaveAsync(
		CharacterAppearanceItemHair appearance,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(appearance);

		CharacterAppearanceItemHairData data = new(appearance.Definition, appearance.Instance);
		return await postgreSqlTransaction.ExecuteAsync(
			async transactionCancellationToken =>
			{
				NpgsqlConnection connection = postgreSqlTransaction.Connection
					?? throw new InvalidOperationException("Збереження appearance-предмета має виконуватися в PostgreSQL-транзакції.");
				NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
					?? throw new InvalidOperationException("Збереження appearance-предмета має виконуватися в PostgreSQL-транзакції.");

				_ = await connection.ExecuteAsync(new CommandDefinition(
					UpsertDefinitionSql,
					new
					{
						ItemDefinitionId = data.Definition.ItemDefinitionId.Value,
						CollectionCode = data.Definition.CollectionCode.Value,
						DrawableId = data.Definition.DrawableId.Value,
						TextureId = data.Definition.TextureId.Value
					},
					transaction,
					cancellationToken: transactionCancellationToken));

				_ = await connection.ExecuteAsync(new CommandDefinition(
					UpsertInstanceSql,
					new
					{
						ItemInstanceId = data.Instance.ItemInstanceId.Value,
						PrimaryColor = data.Instance.PrimaryColor.Index,
						HighlightColor = data.Instance.HighlightColor.Index
					},
					transaction,
					cancellationToken: transactionCancellationToken));

				return appearance;
			},
			cancellationToken);
	}

	private async Task<List<CharacterAppearanceItemHairModel>> QueryModelsAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		return await CharacterAppearanceItemDefinitionQueryExecutor.QueryAsync<CharacterAppearanceItemHairModel>(
			dataSource,
			postgreSqlTransaction,
			sql,
			parameters,
			cancellationToken);
	}
}
