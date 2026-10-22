using System.Reflection;
using Dapper;
using Npgsql;

internal static class CreationConcurrencyChecks
{
    internal static async Task RunAsync(NpgsqlDataSource dataSource, Type persistenceType)
    {
        string schema = "creation_check_" + Guid.NewGuid().ToString("N");
        string lockSql = (string)persistenceType.GetField("FindForUpdateSql", BindingFlags.NonPublic | BindingFlags.Static)!.GetRawConstantValue()!;
        await using var first = await dataSource.OpenConnectionAsync();
        await using var second = await dataSource.OpenConnectionAsync();
        try
        {
            await first.ExecuteAsync($"CREATE SCHEMA {schema}; CREATE TABLE {schema}.characters (item_id uuid PRIMARY KEY, status int); CREATE TABLE {schema}.character_creation_commands (character_id uuid, operation_id uuid, fingerprint text, PRIMARY KEY(character_id,operation_id));");
            await first.ExecuteAsync($"SET search_path TO {schema};");
            await second.ExecuteAsync($"SET search_path TO {schema};");
            Guid id = Guid.NewGuid(), operationId = Guid.NewGuid();
            await first.ExecuteAsync("INSERT INTO characters VALUES (@Id, 1);", new { Id = id });
            await using var firstTransaction = await first.BeginTransactionAsync();
            await first.QuerySingleAsync<Guid>(lockSql, new { Id = id }, firstTransaction);
            await using var secondTransaction = await second.BeginTransactionAsync();
            var waiting = second.QuerySingleAsync<Guid>(lockSql, new { Id = id }, secondTransaction);
            await Task.Delay(150);
            if (waiting.IsCompleted) throw new InvalidOperationException("Concurrent creation must wait for the character row lock");
            await first.ExecuteAsync("UPDATE characters SET status=2 WHERE item_id=@Id; INSERT INTO character_creation_commands VALUES (@Id,@OperationId,'committed');", new { Id = id, OperationId = operationId }, firstTransaction);
            await firstTransaction.CommitAsync();
            await waiting.WaitAsync(TimeSpan.FromSeconds(5));
            int status = await second.QuerySingleAsync<int>("SELECT status FROM characters WHERE item_id=@Id", new { Id = id }, secondTransaction);
            string fingerprint = await second.QuerySingleAsync<string>("SELECT fingerprint FROM character_creation_commands WHERE character_id=@Id AND operation_id=@OperationId", new { Id = id, OperationId = operationId }, secondTransaction);
            if (status != 2 || fingerprint != "committed") throw new InvalidOperationException("A retry must see the committed state and its command receipt after waiting");
            await secondTransaction.CommitAsync();
            Console.WriteLine("PASS: PostgreSQL concurrent row locking and atomic command receipt visibility (isolated schema)");
        }
        finally
        {
            await first.ExecuteAsync($"SET search_path TO public; DROP SCHEMA IF EXISTS {schema} CASCADE;");
            await second.ExecuteAsync("SET search_path TO public;");
        }
    }
}
