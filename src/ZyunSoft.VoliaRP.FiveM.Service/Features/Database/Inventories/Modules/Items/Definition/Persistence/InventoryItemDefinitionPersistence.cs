using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory.Items.Definition;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Definition.Persistence;

/// <summary>
/// PostgreSQL persistence каталогу визначень предметів.
/// </summary>
internal sealed class InventoryItemDefinitionPersistence(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionCache cache,
	PostgreSqlTransaction postgreSqlTransaction) : InventoryItemDefinitionRepository
{
	private const string SelectFields = """
		id AS Id,
		code AS Code,
		type AS Type,
		unit_weight_grams AS UnitWeightGrams,
		is_stackable AS IsStackable,
		max_stack_quantity AS MaxStackQuantity,
		created_at AS CreatedAt,
		updated_at AS UpdatedAt
		""";

	private const string SelectByIdSql = $"""
		SELECT {SelectFields}
		FROM inventory_item_definitions
		WHERE id = @Id;
		""";

	private const string SelectByCodeSql = $"""
		SELECT {SelectFields}
		FROM inventory_item_definitions
		WHERE code = @Code;
		""";

	private const string InsertSql = """
		INSERT INTO inventory_item_definitions (
			code,
			type,
			unit_weight_grams,
			is_stackable,
			max_stack_quantity,
			created_at,
			updated_at
		)
		VALUES (
			@Code,
			@Type,
			@UnitWeightGrams,
			@IsStackable,
			@MaxStackQuantity,
			@CreatedAt,
			@UpdatedAt
		)
		RETURNING id;
		""";

	private const string UpdateSql = """
		UPDATE inventory_item_definitions
		SET
			code = @Code,
			type = @Type,
			unit_weight_grams = @UnitWeightGrams,
			is_stackable = @IsStackable,
			max_stack_quantity = @MaxStackQuantity,
			updated_at = @UpdatedAt
		WHERE id = @Id
		RETURNING id;
		""";

	public override Task<InventoryItemDefinition?> FindByIdAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default)
	{
		return FindAsync(
			SelectByIdSql,
			new { Id = id.Value },
			lookupCancellationToken => cache.FindByIdAsync(id.Value, lookupCancellationToken),
			cancellationToken);
	}

	public override Task<InventoryItemDefinition?> FindByCodeAsync(
		string code,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);
		return FindAsync(
			SelectByCodeSql,
			new { Code = code },
			lookupCancellationToken => cache.FindByCodeAsync(code, lookupCancellationToken),
			cancellationToken);
	}

	public override Task<InventoryItemDefinition> SaveAsync(
		InventoryItemDefinition definition,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(definition);

		return postgreSqlTransaction.ExecuteAsync(
			transactionCancellationToken => SaveInTransactionAsync(definition, transactionCancellationToken),
			cancellationToken);
	}

	private async Task<InventoryItemDefinition?> FindAsync(
		string sql,
		object parameters,
		Func<CancellationToken, Task<InventoryItemDefinitionModel?>> cacheLookup,
		CancellationToken cancellationToken)
	{
		InventoryItemDefinitionModel? model = null;
		if (postgreSqlTransaction.Connection is null)
		{
			model = await cacheLookup(cancellationToken);
		}

		if (model is null)
		{
			if (postgreSqlTransaction.Connection is { } transactionConnection)
			{
				model = await transactionConnection.QuerySingleOrDefaultAsync<InventoryItemDefinitionModel>(new CommandDefinition(
					sql,
					parameters,
					postgreSqlTransaction.Transaction,
					cancellationToken: cancellationToken));
			}
			else
			{
				await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
				model = await connection.QuerySingleOrDefaultAsync<InventoryItemDefinitionModel>(new CommandDefinition(
					sql,
					parameters,
					cancellationToken: cancellationToken));
			}
		}

		if (model is null)
		{
			return null;
		}

		if (postgreSqlTransaction.Connection is null)
		{
			await cache.StoreAsync(model, cancellationToken);
		}
		else
		{
			postgreSqlTransaction.RegisterPostCommit(
				() => cache.StoreAsync(model, CancellationToken.None));
		}

		return model.ToDomain();
	}

	private async Task<InventoryItemDefinition> SaveInTransactionAsync(
		InventoryItemDefinition definition,
		CancellationToken cancellationToken)
	{
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Збереження визначення предмета має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Збереження визначення предмета має виконуватися в PostgreSQL-транзакції.");

		var parameters = new
		{
			definition.Code,
			definition.Type,
			definition.UnitWeightGrams,
			definition.IsStackable,
			definition.MaxStackQuantity,
			definition.CreatedAt,
			definition.UpdatedAt
		};

		var id = definition.Id is null
			? await connection.QuerySingleAsync<long>(new CommandDefinition(
				InsertSql,
				parameters,
				transaction,
				cancellationToken: cancellationToken))
			: await connection.QuerySingleAsync<long>(new CommandDefinition(
				UpdateSql,
				new
				{
					Id = definition.Id.Value.Value,
					parameters.Code,
					parameters.Type,
					parameters.UnitWeightGrams,
					parameters.IsStackable,
					parameters.MaxStackQuantity,
					parameters.UpdatedAt
				},
				transaction,
				cancellationToken: cancellationToken));

		InventoryItemDefinition saved = definition with { Id = new InventoryItemDefinitionId(id) };
		InventoryItemDefinitionModel model = InventoryItemDefinitionModel.FromDomain(saved);
		postgreSqlTransaction.RegisterPostCommit(
			() => cache.StoreAsync(model, CancellationToken.None));

		return saved;
	}
}
