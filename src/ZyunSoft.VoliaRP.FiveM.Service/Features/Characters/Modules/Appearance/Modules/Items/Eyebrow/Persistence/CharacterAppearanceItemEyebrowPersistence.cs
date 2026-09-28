using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Eyebrow.Persistence;

/// <summary>
/// PostgreSQL persistence eyebrow-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemEyebrowPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemRepository inventoryItemRepository,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterAppearanceItemEyebrowRepository
{
	private const string SelectSql = """
		SELECT
			definition.item_definition_id AS ItemDefinitionId,
			definition.collection_code AS CollectionCode,
			definition.style_id AS StyleId,
			appearance_instance.item_instance_id AS InstanceId,
			appearance_instance.color_id AS Color,
			appearance_instance.opacity AS Opacity
		FROM character_eyebrow_instances appearance_instance
		INNER JOIN inventory_item_instances inventory_item
			ON inventory_item.id = appearance_instance.item_instance_id
		INNER JOIN character_eyebrow_definitions definition
			ON definition.item_definition_id = inventory_item.definition_id
		WHERE appearance_instance.item_instance_id = @ItemInstanceId;
		""";

	private const string SelectDefinitionSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			style_id AS StyleId
		FROM character_eyebrow_definitions
		WHERE item_definition_id = @ItemDefinitionId;
		""";

	private const string SelectDefinitionsSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			style_id AS StyleId
		FROM character_eyebrow_definitions
		WHERE (@Cursor IS NULL OR item_definition_id > @Cursor)
			AND (@CollectionCode IS NULL OR collection_code = @CollectionCode)
		ORDER BY item_definition_id
		LIMIT @Limit;
		""";

	private const string UpsertDefinitionSql = """
		INSERT INTO character_eyebrow_definitions (
			item_definition_id,
			collection_code,
			style_id
		)
		VALUES (
			@ItemDefinitionId,
			@CollectionCode,
			@StyleId
		)
		ON CONFLICT (item_definition_id) DO UPDATE SET
			collection_code = EXCLUDED.collection_code,
			style_id = EXCLUDED.style_id;
		""";

	private const string UpsertInstanceSql = """
		INSERT INTO character_eyebrow_instances (
			item_instance_id,
			color_id,
			opacity
		)
		VALUES (
			@ItemInstanceId,
			@ColorId,
			@Opacity
		)
		ON CONFLICT (item_instance_id) DO UPDATE SET
			color_id = EXCLUDED.color_id,
			opacity = EXCLUDED.opacity;
		""";

	public override async Task<CharacterAppearanceItemEyebrowDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemEyebrowModel? model = (await QueryModelsAsync(
			SelectDefinitionSql,
			new { ItemDefinitionId = itemDefinitionId.Value },
			cancellationToken)).SingleOrDefault() ?? throw new CharacterAppearanceItemRequiredException();
		return new CharacterAppearanceItemEyebrowDefinition(
			new InventoryItemDefinitionId(model.ItemDefinitionId),
			new CharacterAppearanceItemCollectionCode(model.CollectionCode),
			new CharacterAppearanceItemIndex(model.StyleId));
	}

	public override async Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemEyebrowDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(query);

		var pageSize = Math.Clamp(query.Limit, 1, 100);
		List<CharacterAppearanceItemEyebrowModel> models = await QueryModelsAsync(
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

		return new CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemEyebrowDefinition>(
			[.. models.Select(static model => new CharacterAppearanceItemEyebrowDefinition(
				new InventoryItemDefinitionId(model.ItemDefinitionId),
				new CharacterAppearanceItemCollectionCode(model.CollectionCode),
				new CharacterAppearanceItemIndex(model.StyleId)))],
			hasNextPage ? new InventoryItemDefinitionId(models[^1].ItemDefinitionId) : null);
	}

	public override async Task<CharacterAppearanceItemEyebrow> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemEyebrowModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<CharacterAppearanceItemEyebrowModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<CharacterAppearanceItemEyebrowModel>(new CommandDefinition(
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

	public override async Task<CharacterAppearanceItemEyebrow> SaveAsync(
		CharacterAppearanceItemEyebrow appearance,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(appearance);

		CharacterAppearanceItemEyebrowData data = new(appearance.Definition, appearance.Instance);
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
						StyleId = data.Definition.StyleId.Value
					},
					transaction,
					cancellationToken: transactionCancellationToken));

				_ = await connection.ExecuteAsync(new CommandDefinition(
					UpsertInstanceSql,
					new
					{
						ItemInstanceId = data.Instance.ItemInstanceId.Value,
						ColorId = data.Instance.Color.Index,
						Opacity = data.Instance.Opacity.Value
					},
					transaction,
					cancellationToken: transactionCancellationToken));

				return appearance;
			},
			cancellationToken);
	}

	private async Task<List<CharacterAppearanceItemEyebrowModel>> QueryModelsAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		return await CharacterAppearanceItemDefinitionQueryExecutor.QueryAsync<CharacterAppearanceItemEyebrowModel>(
			dataSource,
			postgreSqlTransaction,
			sql,
			parameters,
			cancellationToken);
	}
}
