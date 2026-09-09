using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;

/// <summary>
/// PostgreSQL persistence каталогу визначень предметів.
/// </summary>
internal sealed class InventoryItemDefinitionStore(
	NpgsqlDataSource dataSource,
	InventoryItemDefinitionCache cache,
	PostgreSqlTransaction postgreSqlTransaction)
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

	private const string SelectByCodeSql = $"""
		SELECT {SelectFields}
		FROM inventory_item_definitions
		WHERE code = @Code;
		""";

	private const string SelectByIdSql = $"""
		SELECT {SelectFields}
		FROM inventory_item_definitions
		WHERE id = @Id;
		""";

	internal async Task<InventoryItemDefinition> GetByCodeAsync(
		string code,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);

		InventoryItemDefinitionModel? model = await GetCachedByCodeAsync(
			code,
			cancellationToken);

		model ??= await QueryAsync(
			SelectByCodeSql,
			new { Code = code },
			cancellationToken);

		return await HydrateAsync(model, cancellationToken);
	}

	internal async Task<InventoryItemDefinition> GetByIdAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		InventoryItemDefinitionModel? model = await GetCachedByIdAsync(
			id,
			cancellationToken);

		model ??= await QueryAsync(
			SelectByIdSql,
			new { Id = id },
			cancellationToken);

		return await HydrateAsync(model, cancellationToken);
	}

	private Task<InventoryItemDefinitionModel?> GetCachedByCodeAsync(
		string code,
		CancellationToken cancellationToken)
	{
		return postgreSqlTransaction.Connection is null
			? cache.FindByCodeAsync(code, cancellationToken)
			: Task.FromResult<InventoryItemDefinitionModel?>(null);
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
