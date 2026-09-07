using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Template.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence;

/// <summary>
/// Координує читання та збереження інвентаря разом із його вкладеними частинами.
/// </summary>
internal sealed class InventoryPersistence(
	NpgsqlDataSource dataSource,
	InventoryCache cache,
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

	public override async Task<Inventory?> FindByIdAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		if (postgreSqlTransaction.Connection is null)
		{
			InventoryModel? cachedModel = await cache.FindByIdAsync(id, cancellationToken);
			if (cachedModel is not null)
			{
				return cachedModel.ToDomain();
			}
		}

		InventoryModel? model;
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			model = await FindModelAsync(
				transactionConnection,
				postgreSqlTransaction.Transaction,
				id,
				cancellationToken);
		}
		else
		{
			await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
			model = await FindModelAsync(connection, null, id, cancellationToken);
		}

		if (model is null)
		{
			return null;
		}

		Inventory inventory = model.ToDomain();
		if (postgreSqlTransaction.Connection is null)
		{
			await cache.StoreAsync(inventory, cancellationToken);
		}
		else
		{
			postgreSqlTransaction.RegisterPostCommit(
				() => cache.StoreAsync(inventory, CancellationToken.None));
		}

		return inventory;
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
				model.Inventory.OwnerType,
				model.Inventory.OwnerId,
				model.Inventory.Type,
				model.Inventory.CurrentWeightGrams,
				model.Inventory.CreatedAt,
				model.Inventory.UpdatedAt
			},
			transaction,
			cancellationToken: cancellationToken));

		await InventoryContentPersistence.ReplaceAsync(
			connection,
			transaction,
			inventory.Id,
			model.Contents,
			cancellationToken);

		postgreSqlTransaction.RegisterPostCommit(
			() => cache.StoreAsync(inventory, CancellationToken.None));

		return inventory;
	}

	private static async Task<InventoryModel?> FindModelAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		CancellationToken cancellationToken)
	{
		InventoryRecordModel? inventory = await connection.QuerySingleOrDefaultAsync<InventoryRecordModel>(new CommandDefinition(
			SelectSql,
			new
			{
				OwnerType = (short)id.OwnerType,
				id.OwnerId,
				Type = (short)id.Type
			},
			transaction,
			cancellationToken: cancellationToken));

		if (inventory is null)
		{
			return null;
		}

		InventoryTemplateModel template = await InventoryTemplatePersistence.FindAsync(
			connection,
			transaction,
			id,
			cancellationToken)
			?? throw new InventoryTemplateRequiredException();

		IReadOnlyList<InventoryContentModel> contents = await InventoryContentPersistence.FindAsync(
			connection,
			transaction,
			id,
			cancellationToken);

		return new InventoryModel
		{
			Inventory = inventory,
			Template = template,
			Contents = contents
		};
	}
}
