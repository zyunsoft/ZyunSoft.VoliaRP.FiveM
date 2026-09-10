using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Common.Persistence;

/// <summary>
/// Виконує курсорні запити визначень предметів зовнішності в поточному connection або transaction.
/// </summary>
internal static class CharacterAppearanceItemDefinitionQueryExecutor
{
	internal static async Task<List<TModel>> QueryAsync<TModel>(
		NpgsqlDataSource dataSource,
		PostgreSqlTransaction postgreSqlTransaction,
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return [.. await transactionConnection.QueryAsync<TModel>(new CommandDefinition(
				sql,
				parameters,
				postgreSqlTransaction.Transaction,
				cancellationToken: cancellationToken))];
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return [.. await connection.QueryAsync<TModel>(new CommandDefinition(
			sql,
			parameters,
			cancellationToken: cancellationToken))];
	}
}
