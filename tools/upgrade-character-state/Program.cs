using FluentMigrator.Runner;
using Microsoft.Extensions.DependencyInjection;
using ZyunSoft.VoliaRP.FiveM.Migrator.Migrations;
using Npgsql;
using Dapper;
if(args.Contains("--verify-clean", StringComparer.Ordinal))
{
 await VerifyCleanAsync();return;
}
if (!args.Contains("--apply", StringComparer.Ordinal)) throw new InvalidOperationException("Use --apply for the additive live-schema update.");
string connectionString = Environment.GetEnvironmentVariable("ConnectionStrings__Postgres") ?? throw new InvalidOperationException("Database not configured");
await using var connection = new NpgsqlConnection(connectionString);
await connection.OpenAsync();
await using var transaction = await connection.BeginTransactionAsync();
long before = await connection.ExecuteScalarAsync<long>("SELECT count(*) FROM characters", transaction: transaction);
await connection.ExecuteAsync("""
 ALTER TABLE characters
 ADD COLUMN IF NOT EXISTS health_percent double precision NOT NULL DEFAULT 100,
 ADD COLUMN IF NOT EXISTS is_knocked boolean NOT NULL DEFAULT false,
 ADD COLUMN IF NOT EXISTS injury_state jsonb,
 ADD COLUMN IF NOT EXISTS state_observed_at bigint NOT NULL DEFAULT 0;
 DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='characters'::regclass AND conname='ck_characters_health') THEN
 ALTER TABLE characters ADD CONSTRAINT ck_characters_health CHECK (health_percent BETWEEN 0 AND 100),
 ADD CONSTRAINT ck_characters_state_observed_at CHECK (state_observed_at >= 0),
 ADD CONSTRAINT ck_characters_injury_state CHECK ((injury_state IS NULL OR jsonb_typeof(injury_state)='object')
 AND is_knocked=COALESCE(jsonb_typeof(injury_state->'episode')='object',false));
 END IF;
 END $$;
 CREATE TABLE IF NOT EXISTS character_sessions (
 session_id varchar(128) NOT NULL CONSTRAINT pk_character_sessions PRIMARY KEY,
 character_id uuid NOT NULL CONSTRAINT fk_character_sessions_character REFERENCES characters(item_id),
 server_id varchar(64) NOT NULL,player_id integer NOT NULL,started_at bigint NOT NULL,last_seen_at bigint NOT NULL,ended_at bigint,
 CONSTRAINT ck_character_sessions_identity CHECK (length(trim(session_id))>0 AND length(trim(server_id))>0 AND player_id>0),
 CONSTRAINT ck_character_sessions_interval CHECK (started_at>0 AND last_seen_at>=started_at AND (ended_at IS NULL OR ended_at>=last_seen_at)));
 DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='character_sessions'::regclass AND conname='fk_character_sessions_character' AND confdeltype='c') THEN
 ALTER TABLE character_sessions DROP CONSTRAINT fk_character_sessions_character;
 ALTER TABLE character_sessions ADD CONSTRAINT fk_character_sessions_character FOREIGN KEY(character_id) REFERENCES characters(item_id);
 END IF;
 END $$;
 CREATE INDEX IF NOT EXISTS ix_character_sessions_player_time ON character_sessions(server_id,player_id,started_at DESC);
 CREATE INDEX IF NOT EXISTS ix_character_sessions_character_time ON character_sessions(character_id,started_at DESC);
 """, transaction: transaction);
long after = await connection.ExecuteScalarAsync<long>("SELECT count(*) FROM characters", transaction: transaction);
if (before != after) throw new InvalidOperationException("Character count changed; rolling back.");
await transaction.CommitAsync();
Console.WriteLine($"Character state schema upgraded additively; preserved {after} characters.");

static async Task VerifyCleanAsync()
{
 string raw=Environment.GetEnvironmentVariable("ConnectionStrings__Postgres") ?? throw new InvalidOperationException("Database not configured");
 string schema="synchronization_check_"+Guid.NewGuid().ToString("N");
 await using var connection=new NpgsqlConnection(raw);await connection.OpenAsync();
 await connection.ExecuteAsync($"CREATE DATABASE {schema}");
 try
 {
  string isolated=new NpgsqlConnectionStringBuilder(raw){Database=schema}.ConnectionString;
  var services=new ServiceCollection();
  services.AddLogging().AddFluentMigratorCore().ConfigureRunner(runner=>runner.AddPostgres().WithGlobalConnectionString(isolated).ScanIn(typeof(CreateCharactersMigration).Assembly).For.Migrations());
  using var provider=services.BuildServiceProvider();using var scope=provider.CreateScope();
  var runner=scope.ServiceProvider.GetRequiredService<IMigrationRunner>();runner.MigrateUp();
  await using var isolatedConnection=new NpgsqlConnection(isolated);await isolatedConnection.OpenAsync();
  var columns=await isolatedConnection.QueryAsync<string>("SELECT column_name FROM information_schema.columns WHERE table_schema='public' AND table_name='characters'");
  if(!new[]{"health_percent","is_knocked","injury_state","state_observed_at"}.All(columns.Contains))throw new InvalidOperationException("Fresh character schema lacks state columns");
  if(await isolatedConnection.ExecuteScalarAsync<long>("SELECT count(*) FROM character_sessions")!=0)throw new InvalidOperationException("New session history is not empty");
  Console.WriteLine("PASS: all migrations run from zero in an isolated database, including character state and session history");
 }
 finally {NpgsqlConnection.ClearAllPools();await connection.ExecuteAsync($"DROP DATABASE {schema} WITH (FORCE)");}
}
