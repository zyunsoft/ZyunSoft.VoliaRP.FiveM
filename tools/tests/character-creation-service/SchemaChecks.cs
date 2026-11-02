using FluentMigrator.Runner;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;
using Dapper;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;
internal static class SchemaChecks
{
 private static readonly string[] RequiredColumns=["health_percent","injury_phase","injury_consciousness","injury_deadline","state_observed_at"];
 internal static async Task RunAsync()
 {
  string raw=Environment.GetEnvironmentVariable("ConnectionStrings__Postgres")??throw new InvalidOperationException("Database not configured");
  string database="schema_check_"+Guid.NewGuid().ToString("N");
  await using var connection=new NpgsqlConnection(raw);await connection.OpenAsync();
  await connection.ExecuteAsync($"CREATE DATABASE {database}");
  try
  {
   string isolated=new NpgsqlConnectionStringBuilder(raw){Database=database}.ConnectionString;
   var services=new ServiceCollection();
   services.AddLogging().AddFluentMigratorCore().ConfigureRunner(runner=>runner.AddPostgres().WithGlobalConnectionString(isolated).ScanIn(typeof(CreateCharactersMigration).Assembly).For.Migrations());
   using var provider=services.BuildServiceProvider();using var scope=provider.CreateScope();
   var runner=scope.ServiceProvider.GetRequiredService<IMigrationRunner>();runner.MigrateUp();
   await using(var source=NpgsqlDataSource.Create(isolated))
   {
    await using var check=await source.OpenConnectionAsync();
    var columns=await check.QueryAsync<string>("SELECT column_name FROM information_schema.columns WHERE table_schema='public' AND table_name='characters'");
    if(!RequiredColumns.All(columns.Contains))throw new InvalidOperationException("Character state columns missing");
    if(await check.ExecuteScalarAsync<long>("SELECT count(*) FROM character_sessions")!=0)throw new InvalidOperationException("Fresh session history is not empty");
    if(await check.ExecuteScalarAsync<long>("SELECT count(*) FROM lens_item_templates")!=32)throw new InvalidOperationException("Lens catalog seed incomplete");
    await DamageHistoryChecks.RunAsync(source);
    await PositionChecks.RunAsync(true, isolated);
   }
   runner.MigrateDown(0);runner.MigrateUp();
   Console.WriteLine("PASS: all initial migrations from zero, dependency order, catalogs, damage storage, rollback and second clean migration");
  }
  finally {NpgsqlConnection.ClearAllPools();await connection.ExecuteAsync($"DROP DATABASE {database} WITH (FORCE)");}
 }
}
