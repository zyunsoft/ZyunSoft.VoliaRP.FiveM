using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data.Definition.Persistence;

/// <summary>
/// PostgreSQL persistence каталогу визначень предметів.
/// </summary>
internal sealed class InventoryItemDefinitionStore(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionCache cache,
	PostgreSqlTransaction postgreSqlTransaction)
	: InventoryItemDefinitionRepository
{
	private const string SelectFields = """
		id AS Id,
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

	private const string SelectByTypeSql = $"""
		SELECT {SelectFields}
		FROM inventory_item_definitions
		WHERE type = @Type
		ORDER BY id;
		""";

	public override async Task<InventoryItemDefinition> GetAsync(
		InventoryItemDefinitionId id,
		CancellationToken cancellationToken = default)
	{
		InventoryItemDefinitionModel? model = await GetCachedByIdAsync(
			id.Value,
			cancellationToken);

		model ??= await QueryAsync(
			SelectByIdSql,
			new { Id = id },
			cancellationToken);

		return await HydrateAsync(model, cancellationToken);
	}

	public override async Task<InventoryItemDefinition> GetUniqueByTypeAsync(
		InventoryItemType type,
		CancellationToken cancellationToken = default)
	{
		List<InventoryItemDefinitionModel> models = await QueryManyAsync(
			SelectByTypeSql,
			new { Type = type.Value },
			cancellationToken);

		if (models.Count == 0)
		{
			throw new InventoryItemDefinitionRequiredException();
		}

		if (models.Count > 1)
		{
			throw new InventoryItemDefinitionAmbiguousException();
		}

		return await HydrateAsync(models[0], cancellationToken);
	}

	private Task<InventoryItemDefinitionModel?> GetCachedByIdAsync(
		long id,
		CancellationToken cancellationToken)
	{
		return postgreSqlTransaction.Connection is null
			? cache.FindByIdAsync(id, cancellationToken)
			: Task.FromResult<InventoryItemDefinitionModel?>(null);
	}

	private async Task<InventoryItemDefinitionModel?> QueryAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return await transactionConnection.QuerySingleOrDefaultAsync<InventoryItemDefinitionModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken));
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await connection.QuerySingleOrDefaultAsync<InventoryItemDefinitionModel>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken));
	}

	private async Task<List<InventoryItemDefinitionModel>> QueryManyAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return [.. await transactionConnection.QueryAsync<InventoryItemDefinitionModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return [.. await connection.QueryAsync<InventoryItemDefinitionModel>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken))];
	}

	private async Task<InventoryItemDefinition> HydrateAsync(
		InventoryItemDefinitionModel? model,
		CancellationToken cancellationToken)
	{
		if (model is null)
		{
			throw new InventoryItemDefinitionRequiredException();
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
}
