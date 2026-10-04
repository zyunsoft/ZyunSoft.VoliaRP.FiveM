using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Content;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Content.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Template.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;

/// <summary>
/// Координує читання та збереження інвентаря разом із його вкладеними частинами.
/// </summary>
internal sealed class InventoryPersistence(
	NpgsqlDataSource dataSource,
	InventoryCache cache,
	InventoryContentStore contentStore,
	InventoryFactory inventoryFactory,
	PostgreSqlTransaction postgreSqlTransaction) : InventoryRepository
{
	private const string SelectSql = """
		SELECT
			owner_type AS OwnerType,
			owner_id AS OwnerId,
			type AS Type,
			current_weight_grams AS CurrentWeightGrams,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventories
		WHERE owner_type = @OwnerType
			AND owner_id = @OwnerId
			AND type = @Type;
		""";

	private const string SelectForUpdateSql = """
		SELECT
			owner_type AS OwnerType,
			owner_id AS OwnerId,
			type AS Type,
			current_weight_grams AS CurrentWeightGrams,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventories
		WHERE owner_type = @OwnerType
			AND owner_id = @OwnerId
			AND type = @Type
		FOR UPDATE;
		""";

	private const string UpsertSql = """
		INSERT INTO inventories (
			owner_type,
			owner_id,
			type,
			current_weight_grams,
			created_at,
			updated_at
		)
		VALUES (
			@OwnerType,
			@OwnerId,
			@Type,
			@CurrentWeightGrams,
			@CreatedAt,
			@UpdatedAt
		)
		ON CONFLICT (owner_type, owner_id, type) DO UPDATE SET
			current_weight_grams = EXCLUDED.current_weight_grams,
			updated_at = EXCLUDED.updated_at;
		""";

	public override async Task<Inventory> GetAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		InventoryModel? model = await cache.FindAsync(id, cancellationToken);
		if (model is null)
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await FindModelAsync(
				connection,
				null,
				id,
				cancellationToken);
		}

		return model?.ToDomain(inventoryFactory)
			?? throw new InventoryRequiredException();
	}

	public override async Task<Inventory> GetForUpdateAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Пошук інвентаря з блокуванням має виконуватися в PostgreSQL-транзакції.");

		postgreSqlTransaction.RegisterPostCommit(
			() => cache.RemoveAsync(id, CancellationToken.None));

		InventoryModel? model = await FindModelAsync(
			connection,
			postgreSqlTransaction.Transaction,
			id,
			cancellationToken,
			forUpdate: true);

		return model?.ToDomain(inventoryFactory)
			?? throw new InventoryRequiredException();
	}

	public override async Task<InventoryTemplate> GetTemplateAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		InventoryTemplateModel model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await InventoryTemplateStore.GetAsync(
				transactionConnection,
				postgreSqlTransaction.Transaction,
				id,
				forUpdate: true,
				cancellationToken: cancellationToken);
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await InventoryTemplateStore.GetAsync(
				connection,
				null,
				id,
				cancellationToken: cancellationToken);
		}

		return model.ToDomain();
	}

	public override Task<Inventory> SaveAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(inventory, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<Inventory> SaveInTransactionAsync(
		Inventory inventory,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження інвентаря має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження інвентаря має виконуватися в PostgreSQL-транзакції.");

		InventoryModel model = InventoryModel.FromDomain(inventory);
		_ = await connection.ExecuteAsync(new CommandDefinition(
			UpsertSql,
			new
			{
				model.OwnerType,
				model.OwnerId,
				model.Type,
				model.CurrentWeightGrams,
				model.CreatedAt,
				model.UpdatedAt
			},
			transaction,
			cancellationToken: cancellationToken));

		await contentStore.UpdateAsync(
			inventory.Id,
			model.Contents,
			cancellationToken);

		postgreSqlTransaction.RegisterPostCommit(
			() => cache.RemoveAsync(inventory.Id, CancellationToken.None));

		return inventory;
	}

	private async Task<InventoryModel?> FindModelAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		CancellationToken cancellationToken,
		bool forUpdate = false)
	{
		InventoryModel? inventory = await connection.QuerySingleOrDefaultAsync<InventoryModel>(new CommandDefinition(
			forUpdate ? SelectForUpdateSql : SelectSql,
			new
			{
				OwnerType = id.OwnerType.Value,
				id.OwnerId,
				Type = id.Type.Value
			},
			transaction,
			cancellationToken: cancellationToken));

		if (inventory is null)
		{
			return null;
		}

		InventoryTemplateModel template = await InventoryTemplateStore.GetAsync(
			connection,
			transaction,
			id,
			cancellationToken: cancellationToken);

		IReadOnlyList<InventoryContentModel> contents = await contentStore.FindAsync(
			id,
			cancellationToken);

		return new InventoryModel
		{
			OwnerType = id.OwnerType.Value,
			OwnerId = id.OwnerId,
			Type = id.Type.Value,
			CurrentWeightGrams = inventory.CurrentWeightGrams,
			CreatedAt = inventory.CreatedAt,
			UpdatedAt = inventory.UpdatedAt,
			Template = template,
			Contents = contents
		};
	}
}
