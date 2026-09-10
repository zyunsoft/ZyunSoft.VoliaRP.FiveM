using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories.Items.Instance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.AppearanceItems.Eyebrow.Persistence;

/// <summary>
/// PostgreSQL persistence eyebrow-предмета зовнішності.
/// </summary>
internal sealed class CharacterAppearanceItemEyebrowPersistence(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction) : CharacterAppearanceItemEyebrowRepository
{
	private const string SelectSql = """
		SELECT
			definition.item_definition_id AS ItemDefinitionId,
			definition.collection_code AS CollectionCode,
			definition.style_id AS StyleId,
			appearance_instance.item_instance_id AS ItemInstanceId,
			appearance_instance.color_id AS ColorId,
			appearance_instance.opacity AS Opacity
		FROM character_eyebrow_instances appearance_instance
		INNER JOIN inventory_item_instances inventory_item
			ON inventory_item.id = appearance_instance.item_instance_id
		INNER JOIN character_eyebrow_definitions definition
			ON definition.item_definition_id = inventory_item.definition_id
		WHERE appearance_instance.item_instance_id = @ItemInstanceId;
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

		return model?.ToDomain() ?? throw new CharacterAppearanceItemRequiredException();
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
}
