using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;


namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Tattoo.Persistence;

/// <summary>
/// PostgreSQL persistence tattoo-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemTattooPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemRepository inventoryItemRepository,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterAppearanceItemTattooRepository
{
	private const string SelectSql = """
		SELECT
			definition.item_definition_id AS ItemDefinitionId,
			definition.collection_code AS CollectionCode,
			definition.zone AS Zone,
			definition.overlay_id AS OverlayId,
			appearance_instance.item_instance_id AS InstanceId,
			appearance_instance.color_id AS Color,
			appearance_instance.opacity AS Opacity
		FROM character_tattoo_instances appearance_instance
		INNER JOIN inventory_item_instances inventory_item
			ON inventory_item.id = appearance_instance.item_instance_id
		INNER JOIN character_tattoo_definitions definition
			ON definition.item_definition_id = inventory_item.definition_id
		WHERE appearance_instance.item_instance_id = @ItemInstanceId;
		""";

	private const string SelectDefinitionSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			zone AS Zone,
			overlay_id AS OverlayId
		FROM character_tattoo_definitions
		WHERE item_definition_id = @ItemDefinitionId;
		""";

	private const string SelectDefinitionsSql = """
		SELECT
			item_definition_id AS ItemDefinitionId,
			collection_code AS CollectionCode,
			zone AS Zone,
			overlay_id AS OverlayId
		FROM character_tattoo_definitions
		WHERE (@Cursor IS NULL OR item_definition_id > @Cursor)
			AND (@CollectionCode IS NULL OR collection_code = @CollectionCode)
		ORDER BY item_definition_id
		LIMIT @Limit;
		""";

	private const string UpsertDefinitionSql = """
		INSERT INTO character_tattoo_definitions (
			item_definition_id,
			collection_code,
			zone,
			overlay_id
		)
		VALUES (
			@ItemDefinitionId,
			@CollectionCode,
			@Zone,
			@OverlayId
		)
		ON CONFLICT (item_definition_id) DO UPDATE SET
			collection_code = EXCLUDED.collection_code,
			zone = EXCLUDED.zone,
			overlay_id = EXCLUDED.overlay_id;
		""";

	private const string UpsertInstanceSql = """
		INSERT INTO character_tattoo_instances (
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

	public override async Task<CharacterAppearanceItemTattooDefinition> GetDefinitionAsync(
		InventoryItemDefinitionId itemDefinitionId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemTattooModel? model = (await QueryModelsAsync(
			SelectDefinitionSql,
			new { ItemDefinitionId = itemDefinitionId.Value },
			cancellationToken)).SingleOrDefault() ?? throw new CharacterAppearanceItemRequiredException();
		return new CharacterAppearanceItemTattooDefinition(
			new InventoryItemDefinitionId(model.ItemDefinitionId),
			new CharacterAppearanceItemCollectionCode(model.CollectionCode),
			new CharacterAppearanceItemTattooZoneId(model.Zone),
			new CharacterAppearanceItemIndex(model.OverlayId));
	}

	public override async Task<CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemTattooDefinition>> GetDefinitionsAsync(
		CharacterAppearanceItemDefinitionQuery query,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(query);

		var pageSize = Math.Clamp(query.Limit, 1, 100);
		List<CharacterAppearanceItemTattooModel> models = await QueryModelsAsync(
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

		return new CharacterAppearanceItemDefinitionPage<CharacterAppearanceItemTattooDefinition>(
			[.. models.Select(static model => new CharacterAppearanceItemTattooDefinition(
				new InventoryItemDefinitionId(model.ItemDefinitionId),
				new CharacterAppearanceItemCollectionCode(model.CollectionCode),
				new CharacterAppearanceItemTattooZoneId(model.Zone),
				new CharacterAppearanceItemIndex(model.OverlayId)))],
			hasNextPage ? new InventoryItemDefinitionId(models[^1].ItemDefinitionId) : null);
	}

	public override async Task<CharacterAppearanceItemTattoo> GetAsync(
		ItemInstanceId itemInstanceId,
		CancellationToken cancellationToken = default)
	{
		CharacterAppearanceItemTattooModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await transactionConnection.QuerySingleOrDefaultAsync<CharacterAppearanceItemTattooModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await connection.QuerySingleOrDefaultAsync<CharacterAppearanceItemTattooModel>(new CommandDefinition(
				SelectSql,
				new { ItemInstanceId = itemInstanceId.Value },
				cancellationToken: cancellationToken));
		}

		if (model is null)
		{
			throw new CharacterAppearanceItemTattooNotFoundException();
		}

		InventoryItem item = await inventoryItemRepository.GetAsync(itemInstanceId, cancellationToken);
		return model.ToDomain(item);
	}

	public override async Task<CharacterAppearanceItemTattoo> SaveAsync(
		CharacterAppearanceItemTattoo appearance,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(appearance);

		CharacterAppearanceItemTattooData data = new(appearance.Definition, appearance.Instance);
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
						Zone = data.Definition.Zone.Value,
						OverlayId = data.Definition.OverlayId.Value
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

	private async Task<List<CharacterAppearanceItemTattooModel>> QueryModelsAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		return await CharacterAppearanceItemDefinitionQueryExecutor.QueryAsync<CharacterAppearanceItemTattooModel>(
			dataSource,
			postgreSqlTransaction,
			sql,
			parameters,
			cancellationToken);
	}
}
